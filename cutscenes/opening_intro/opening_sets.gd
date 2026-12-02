class_name OpeningSets
extends RefCounted
## 3D stages for OpeningIntro: Act 1 rainy FOINT transit stop + elevated viaduct + city bus, Act 2 bus window vignette + rainy nameless apartment exterior + dingy lobby, Act 3 claustrophobic elevator + hot-swappable chaotic hallways.

const BUS_STAGE_GLB := "res://assets/vehicles/city/busStage.glb"      # tools/cars/stage_bus.py: the city bus with a doorway to walk through and a saloon to see into
const BUS_LIGHTS_SHADER := "res://levels/shaders/car_lights.gdshader"
const KERB_Z := 0.9      # the station's kerb line: pavement on the -Z side, road on the +Z side
# The stage bus in its own frame (+Z ahead, +X its left, the road side; the doorway is on its right, the kerb side). tools/cars/stage_bus.py STAGE_DOOR / STAGE_FLOOR.
const BUS_DOOR_Z := -0.975      # the doorway's middle, along the bus
const BUS_DOOR_W := 1.15
const BUS_FLANK := 1.27         # the kerb-side skin, from the centre line
const BUS_FLOOR := 0.47         # the low floor, over the road
const BUS_SEAT := 0.47          # a seat's top, over that floor
# The station: the bus runs along the kerb heading -X (2026-12-02: it used to head +X and open its driver's door to the pavement: the fleet's bus has no other),
# so a point of the bus is at world (bus_x - local z, y, BUS_LANE_Z + local x). It stops with the doorway in front of the bench.
const BUS_LANE_Z := KERB_Z + 0.08 + BUS_FLANK
const PROG_LANE_X := -0.35      # where Prog sits, and the line he walks to the doorway
const BENCH_SEAT := 0.425       # the shelter bench's seat, over the pavement
const BUS_STOP_X := PROG_LANE_X + BUS_DOOR_Z
const STREET_BUS_Z := 1.15 + 0.12 + BUS_FLANK      # the street outside the building: the bus's centre line, off that kerb
# The building: the street door is hinged here with its leaf to +X and swings in (to -Z); the lobby's floor; the face of the lift's call button.
const ENTRY_HINGE := Vector3(-0.82, 0.55, -3.95)
const LOBBY_Y := 0.55
const LOBBY_BTN := Vector3(1.06, 1.56, -13.83)
const APT_WALL_Z := 4.8      # the real apartment's outer wall, the corridor's side of it (levels/apartment/apt_wakeup.gd OUT_Z1 + OUT_T)
const RIDE_SEAT := Vector2(0.62, 0.30)      # the bus ride: Prog's seat in the bus's frame (x toward its left wall, z along it)


## The intro's bus: the model, its two door leaves, its wheels and its lamps.
class StageBus:
	var root: Node3D
	var door_a: Node3D      # the leaf hinged on the doorway's front edge
	var door_b: Node3D      # ... and the one on its back edge
	var wheels: Array[Node3D] = []
	var head_l: SpotLight3D
	var head_r: SpotLight3D
	var cabin: Array[OmniLight3D] = []

	## k: 0 shut, 1 open: both leaves swung out over the kerb, clear of whoever stands in the vestibule (swung in, they shut through Prog)
	func set_doors(k: float) -> void:
		if door_a != null:
			door_a.rotation.y = 1.5 * k
		if door_b != null:
			door_b.rotation.y = -1.5 * k

	## the wheels after `dist` metres of road (0.48 m tyres)
	func roll(dist: float) -> void:
		for w: Node3D in wheels:
			w.rotation.x = dist / 0.48

var root: Node3D
var station_root: Node3D
var bus_ride_root: Node3D
var street_lobby_root: Node3D
var apt_hall_root: Node3D
var apt_hall_tube_mat: StandardMaterial3D
var apt_hall_light: OmniLight3D
var elevator_root: Node3D

# Act 1 moving/dynamic handles
var train_node: Node3D
var train_spark_light: OmniLight3D
var shelter_light: SpotLight3D
var shelter_tube_mat: StandardMaterial3D
var bus_a1: StageBus
var station_rain: MeshInstance3D
var station_rain_mat: ShaderMaterial
var station_beacons: Array[MeshInstance3D] = []

# Act 2A bus ride handles
var bus_ride: StageBus
var ride_window_mat: ShaderMaterial
var ride_scroll_a: Node3D
var ride_scroll_b: Node3D
var ride_sweep_light: OmniLight3D
var ride_cabin_light: OmniLight3D

# Act 2B/2C street & lobby handles
var bus_a2: StageBus
var street_rain: MeshInstance3D
var street_rain_mat: ShaderMaterial
var entry_lamp_light: OmniLight3D
var entry_lamp_mat: StandardMaterial3D
var entry_door_pivot: Node3D
var lobby_flick_light: OmniLight3D
var lobby_flick_mat: StandardMaterial3D
var lobby_drop: MeshInstance3D
var lobby_ripple: MeshInstance3D
var lobby_ripple_mat: StandardMaterial3D
var lobby_elev_door_l: Node3D
var lobby_elev_door_r: Node3D
var lobby_btn_mat: StandardMaterial3D
var lobby_btn_light: OmniLight3D
var lobby_car_light: OmniLight3D

# Act 3 elevator & modular hallway handles
var elev_door_l: Node3D
var elev_door_r: Node3D
var elev_tube_light: OmniLight3D
var elev_tube_mat: StandardMaterial3D
var elev_floor_label: Label3D
var elev_btn_mats: Array[StandardMaterial3D] = []
var elev_goo_splat: Node3D
var hall_light_a: OmniLight3D
var hall_light_b: OmniLight3D
var hall_wall_mat: StandardMaterial3D
var hall_fx_groups: Dictionary = {}      # floor_num -> Node3D
var hall_sparks: Array[MeshInstance3D] = []
var hall_flames: Array[MeshInstance3D] = []
var hall_meat_vine: Node3D
var hall_laser_beam: MeshInstance3D
var hall_cult_ring: MeshInstance3D


func build(parent: Node3D) -> void:
	root = Node3D.new()
	root.name = "OpeningStage"
	parent.add_child(root)
	_build_station()
	_build_bus_ride()
	_build_street_and_lobby()
	_build_elevator()
	_build_apt_hall()
	set_stage(&"none")


func dispose() -> void:
	if root != null and is_instance_valid(root):
		root.queue_free()
	root = null


## Show exactly one act stage at a time so inactive lights & geometry cost zero GPU time.
func set_stage(which: StringName) -> void:
	station_root.visible = which == &"station"
	bus_ride_root.visible = which == &"bus_ride"
	street_lobby_root.visible = which == &"street_lobby"
	elevator_root.visible = which == &"elevator"
	apt_hall_root.visible = which == &"apt_hall"


# ==============================================================================
# Helpers (PS2-era chunky readability, shared materials)
# ==============================================================================

static func _mat(hex: int, rough: float = 0.88, metal: float = 0.0, spec: float = 0.25) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.hex((hex << 8) | 0xff)
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = spec
	return m


static func _emissive(hex: int, energy: float = 1.6, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var c := Color.hex((hex << 8) | 0xff)
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.roughness = 0.4
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func _glass(hex: int, alpha: float = 0.32, rough: float = 0.14) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var c := Color.hex((hex << 8) | 0xff)
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = rough
	m.metallic_specular = 0.75
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _box(par: Node3D, sz: Vector3, pos: Vector3, mat: Material, shadow: bool = true) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = sz
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	par.add_child(mi)
	return mi


static func _cyl(par: Node3D, r0: float, r1: float, h: float, pos: Vector3, mat: Material, segs: int = 10, shadow: bool = true) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r0
	c.bottom_radius = r1
	c.height = h
	c.radial_segments = segs
	c.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	par.add_child(mi)
	return mi


static func _omni(par: Node3D, hex: int, energy: float, rng: float, pos: Vector3, shadow: bool = false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color.hex((hex << 8) | 0xff)
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.8
	l.shadow_enabled = shadow
	l.position = pos
	par.add_child(l)
	return l


static func _make_rain_mesh(par: Node3D, count: int, roof_box: Vector4, roof_y: float, floor_y: float) -> Array:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	v.resize(count * 4)
	uv.resize(count * 4)
	idx.resize(count * 6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4149
	for i in count:
		var b := Vector3(rng.randf() * 34.0, rng.randf() * 24.0, rng.randf() * 34.0)
		for c in 4:
			v[i * 4 + c] = b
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
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://cutscenes/opening_intro/opening_rain.gdshader")
	sm.set_shader_parameter(&"roof_box", roof_box)
	sm.set_shader_parameter(&"roof_y", roof_y)
	sm.set_shader_parameter(&"floor_y", floor_y)
	mesh.surface_set_material(0, sm)
	var mi := MeshInstance3D.new()
	mi.name = "OpeningRain"
	mi.mesh = mesh
	mi.extra_cull_margin = 4096.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	par.add_child(mi)
	return [mi, sm]


## Instantiate assets/vehicles/city/bus.glb with clean Neo-Gotham night materials + headlights + taillights.
## The intro's bus: tools/cars/stage_bus.py's model in materials that take this scene's real lights (the hub's car shaders carry FOINT CITY's painted light).
## Paint, glass and lamps keep the fleet's split: the parts read their colour from the vertex colours, the lamps their colour and strength.
static func _spawn_stage_bus(par: Node3D, with_headlights: bool, cabin_energy: float) -> StageBus:
	var bus := StageBus.new()
	bus.root = Node3D.new()
	bus.root.name = "StageBus"
	par.add_child(bus.root)
	var sc: Node3D = (load(BUS_STAGE_GLB) as PackedScene).instantiate()
	bus.root.add_child(sc)
	var paint_m := _mat(0x1b2136, 0.34, 0.2, 0.6)
	var parts_m := StandardMaterial3D.new()
	parts_m.vertex_color_use_as_albedo = true
	parts_m.roughness = 0.6
	parts_m.metallic_specular = 0.35
	var glass_m := _glass(0x24384c, 0.34, 0.08)
	var lights_m := ShaderMaterial.new()
	lights_m.shader = load(BUS_LIGHTS_SHADER)
	lights_m.set_shader_parameter(&"gain", 2.4)
	var stack: Array[Node] = [sc]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		var nm := String(n.name)
		if n is Node3D and nm.begins_with("DoorA"):
			bus.door_a = n as Node3D
		elif n is Node3D and nm.begins_with("DoorB"):
			bus.door_b = n as Node3D
		elif n is Node3D and nm.begins_with("Wheel_"):
			bus.wheels.append(n as Node3D)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var mi := n as MeshInstance3D
			for si in mi.mesh.get_surface_count():
				var om := mi.mesh.surface_get_material(si)
				var rn := String(om.resource_name) if om != null else ""
				if rn == "CarPaint":
					mi.set_surface_override_material(si, paint_m)
				elif rn == "CarGlass":
					mi.set_surface_override_material(si, glass_m)
				elif rn == "CarLights":
					mi.set_surface_override_material(si, lights_m)
				else:
					mi.set_surface_override_material(si, parts_m)
	# the saloon's sickly tubes, as light: three down the aisle. No shadows, so they also throw the windows' and the doorway's glow on the wet pavement beside it.
	for lz: float in [2.7, -0.7, -3.9]:
		bus.cabin.append(_omni(bus.root, 0xc8f0cc, cabin_energy, 4.6, Vector3(0.0, 2.35, lz), false))
	_omni(bus.root, 0xff2228, 1.6, 8.0, Vector3(0.0, 1.4, -6.2), false)      # the tail lamps' red on the road behind it
	if with_headlights:
		for sx: float in [-0.66, 0.66]:
			var sp := SpotLight3D.new()
			sp.light_color = Color.hex(0xeef6ffff)
			sp.light_energy = 18.0
			sp.spot_range = 34.0
			sp.spot_attenuation = 1.5
			sp.spot_angle = 34.0
			sp.spot_angle_attenuation = 1.2
			sp.position = Vector3(sx, 1.0, 5.82)
			sp.rotation = Vector3(-0.08, PI, 0.0)      # SpotLight points -Z by default; flip to +Z
			bus.root.add_child(sp)
			if sx < 0.0:
				bus.head_l = sp
			else:
				bus.head_r = sp
	return bus


# ==============================================================================
# SET 1: Rainy FOINT Transit Stop (Neo-Gotham 60/30/10)
# ==============================================================================

func _build_station() -> void:
	station_root = Node3D.new()
	station_root.name = "Act1_Station"
	root.add_child(station_root)

	# Wet Neo-Gotham street & sidewalk
	var road_m := _mat(0x090810, 0.16, 0.08, 0.85)
	var walk_m := _mat(0x13111c, 0.24, 0.04, 0.65)
	var curb_m := _mat(0x1c1926, 0.35, 0.0, 0.4)
	var puddle_m := _mat(0x0d1220, 0.05, 0.15, 1.0)
	# The kerb is at z = +0.9 (it was at z = 0): Owner and Klorky argue at z = 0.1..0.4, which used to be past the kerb
	# with their feet in the air over the road, and the bus (near side at z = 1.1) now pulls up against it.
	_box(station_root, Vector3(140.0, 0.2, 26.0), Vector3(0.0, -0.1, 10.0), road_m, false)
	_box(station_root, Vector3(140.0, 0.3, 12.9), Vector3(0.0, 0.0, -5.55), walk_m, false)
	_box(station_root, Vector3(140.0, 0.17, 0.24), Vector3(0.0, 0.075, KERB_Z), curb_m, false)
	# Subtle faded yellow curb stripes & road center dashes
	var dash_m := _mat(0x504632, 0.45, 0.0, 0.3)
	for i in range(-12, 13):
		_box(station_root, Vector3(2.4, 0.012, 0.14), Vector3(float(i) * 5.2, 0.008, 5.2), dash_m, false)
	# Wet puddle sheen patches catching light near the curb
	for p: Array in [[-1.8, 2.2, 2.2, 1.4], [1.9, 0.05, 2.1, 1.2], [0.2, -0.65, 1.9, 1.1], [3.6, 2.6, 2.8, 1.5]]:
		_box(station_root, Vector3(p[2], 0.008, p[3]), Vector3(p[0], 0.154 if float(p[1]) < KERB_Z else 0.006, p[1]), puddle_m, false)

	# Concrete alley backdrop wall behind the sidewalk (dark Neo-Gotham mass)
	var bldg_m := _mat(0x0c0916, 0.85, 0.0, 0.15)
	var trim_m := _mat(0x161224, 0.75, 0.08, 0.25)
	_box(station_root, Vector3(96.0, 26.0, 6.0), Vector3(0.0, 13.0, -9.2), bldg_m, false)
	for x_p: float in [-20.0, -10.0, -4.5, 4.5, 11.0, 20.0]:
		_box(station_root, Vector3(0.9, 26.0, 0.7), Vector3(x_p, 13.0, -6.1), trim_m, false)
	# Sparse glowing vertical cyan window strips on back wall upper floors
	var win_cyan := _emissive(0x44ccff, 1.5)
	var win_blue := _emissive(0x98c4ff, 1.3)
	var win_amber := _emissive(0xff9b38, 1.4)
	for row in 4:
		var wy := 6.0 + float(row) * 4.2
		for col in range(-5, 6):
			if (row * 7 + col * 13) % 3 == 0:
				continue
			var wm := win_amber if (row == 1 and col == 2) else (win_cyan if (row + col) % 2 == 0 else win_blue)
			_box(station_root, Vector3(2.2, 0.65, 0.08), Vector3(float(col) * 6.8, wy, -6.16), wm, false)

	# ---- Bus shelter & bench (Prog sits at x=-0.35, z=-2.42, facing +Z) ----
	var steel_m := _mat(0x1c1e28, 0.55, 0.45, 0.45)
	var rust_m := _mat(0x2d1e19, 0.85, 0.2, 0.2)
	var wood_m := _mat(0x282124, 0.52, 0.0, 0.45)      # rain-darkened bench slats
	var glass_m := _glass(0x52687e, 0.28, 0.18)
	var shelter := Node3D.new()
	shelter.name = "BusShelter"
	station_root.add_child(shelter)
	# Four vertical steel posts
	for sx: float in [-2.05, 2.05]:
		for sz: float in [-3.05, -1.45]:
			_cyl(shelter, 0.055, 0.06, 2.55, Vector3(sx, 0.15 + 1.275, sz), steel_m, 8)
	# Slanted roof canopy + drip gutter
	var roof := _box(shelter, Vector3(4.5, 0.12, 2.15), Vector3(0.0, 2.72, -2.2), steel_m)
	roof.rotation.x = -0.06
	_box(shelter, Vector3(4.52, 0.09, 0.08), Vector3(0.0, 2.64, -1.16), rust_m)
	# Back & side windbreak glass panels + mullions
	_box(shelter, Vector3(3.96, 2.15, 0.04), Vector3(0.0, 1.35, -3.05), glass_m, false)
	_box(shelter, Vector3(0.04, 2.15, 1.48), Vector3(-2.05, 1.35, -2.25), glass_m, false)
	_box(shelter, Vector3(0.04, 2.15, 1.48), Vector3(2.05, 1.35, -2.25), glass_m, false)
	_box(shelter, Vector3(4.1, 0.07, 0.07), Vector3(0.0, 0.42, -3.05), steel_m)
	_box(shelter, Vector3(4.1, 0.07, 0.07), Vector3(0.0, 2.45, -3.05), steel_m)
	# Dim backlit transit route map on right-side back panel (abstract cyan lines, no clutter text)
	_box(shelter, Vector3(0.95, 1.15, 0.05), Vector3(1.15, 1.52, -2.98), _mat(0x111822, 0.4, 0.0, 0.4), false)
	_box(shelter, Vector3(0.82, 1.0, 0.02), Vector3(1.15, 1.52, -2.94), _emissive(0x286688, 0.45), false)
	# Wet wooden slat bench, 2.7 m wide, its seat BENCH_SEAT over the pavement (5 cm lower than it was: Prog's legs are short, and his thighs sloped off the old one)
	var seat_y := 0.15 + BENCH_SEAT
	for lx: float in [-1.1, 1.1]:
		_box(shelter, Vector3(0.08, BENCH_SEAT - 0.05, 0.52), Vector3(lx, 0.15 + (BENCH_SEAT - 0.05) * 0.5, -2.42), steel_m)
	for si in 3:
		_box(shelter, Vector3(2.7, 0.05, 0.14), Vector3(0.0, seat_y - 0.025, -2.60 + float(si) * 0.17), wood_m)
	for bi in 2:
		var slat := _box(shelter, Vector3(2.7, 0.13, 0.045), Vector3(0.0, seat_y + 0.235 + float(bi) * 0.18, -2.76), wood_m)
		slat.rotation.x = -0.14
	# Overhead shelter fluorescent fixture + crisp pool Spotlight
	shelter_tube_mat = _emissive(0xbce8ff, 3.2)
	_box(shelter, Vector3(2.3, 0.06, 0.14), Vector3(0.0, 2.61, -2.22), shelter_tube_mat, false)
	shelter_light = SpotLight3D.new()
	shelter_light.light_color = Color.hex(0x90ccffff)
	shelter_light.light_energy = 3.8
	shelter_light.spot_range = 12.0
	shelter_light.spot_attenuation = 1.35
	shelter_light.spot_angle = 66.0
	shelter_light.spot_angle_attenuation = 0.9
	shelter_light.shadow_enabled = true
	shelter_light.position = Vector3(0.0, 2.55, -2.05)
	shelter_light.rotation.x = -PI * 0.44
	shelter.add_child(shelter_light)
	# Soft fill for wet pavement where Owner & Klorky stand (z = -0.4..+0.9) + cool rim from street side
	_omni(shelter, 0x6ba6e8, 2.2, 10.5, Vector3(0.0, 2.4, 0.45), false)
	_omni(shelter, 0x7db8ff, 1.8, 9.0, Vector3(-1.2, 2.2, 1.35), false)

	# Street props: leaning bus stop pole, battered wet trash bin, distant streetlamps
	# The stop's pole stands at the kerb (it stood at z = -0.55, in the middle of the lane Owner storms off along).
	_cyl(station_root, 0.045, 0.05, 3.4, Vector3(3.15, 0.15 + 1.7, KERB_Z - 0.28), steel_m, 8)
	_box(station_root, Vector3(0.45, 0.62, 0.05), Vector3(3.15, 3.15, KERB_Z - 0.28), _emissive(0x3a92b8, 0.6), false)
	_cyl(station_root, 0.28, 0.24, 0.85, Vector3(-2.85, 0.15 + 0.425, -1.65), rust_m, 10)
	# Flanking streetlamps (warm amber on far left, violet-white on far right — Batman Beyond palette)
	for lp: Array in [[-11.0, -0.6, 0xffa654, 4.5], [12.5, -0.6, 0x98b4ff, 4.0]]:
		_cyl(station_root, 0.07, 0.09, 6.2, Vector3(lp[0], 3.25, lp[1]), steel_m, 8, false)
		_box(station_root, Vector3(0.12, 0.1, 1.6), Vector3(lp[0], 6.25, float(lp[1]) + 0.75), steel_m, false)
		_box(station_root, Vector3(0.32, 0.1, 0.55), Vector3(lp[0], 6.18, float(lp[1]) + 1.45), _emissive(int(lp[2]), 3.5), false)
		_omni(station_root, int(lp[2]), float(lp[3]), 18.0, Vector3(lp[0], 5.6, float(lp[1]) + 1.5), false)

	# ---- Elevated Concrete Viaduct & Animated Monorail Train (z = +13.5, y = 7.2) ----
	var via_m := _mat(0x100d1a, 0.9, 0.0, 0.15)
	_box(station_root, Vector3(160.0, 1.2, 4.2), Vector3(0.0, 7.2, 13.5), via_m, false)
	_box(station_root, Vector3(160.0, 0.55, 0.22), Vector3(0.0, 8.0, 11.45), trim_m, false)
	_box(station_root, Vector3(160.0, 0.55, 0.22), Vector3(0.0, 8.0, 15.55), trim_m, false)
	for px: float in [-32.0, -16.0, 0.0, 16.0, 32.0]:
		_box(station_root, Vector3(1.5, 7.2, 2.2), Vector3(px, 3.6, 13.5), via_m, false)
		_box(station_root, Vector3(1.6, 0.14, 0.08), Vector3(px, 6.2, 12.38), _emissive(0x3cb4f0, 2.2), false)
	# Cool Neo-Gotham under-viaduct wash so Shot 1 viaduct & elevated train pop against the violet rain
	_omni(station_root, 0x4c7ce0, 5.5, 26.0, Vector3(0.0, 9.5, 11.2), false)
	_omni(station_root, 0x8654e8, 4.0, 24.0, Vector3(-14.0, 8.8, 12.0), false)

	train_node = Node3D.new()
	train_node.name = "ElevatedTrain"
	train_node.position = Vector3(-80.0, 7.85, 13.5)
	station_root.add_child(train_node)
	var car_m := _mat(0x151422, 0.45, 0.35, 0.5)
	var train_win := _emissive(0xb8ecff, 2.8)
	var train_head := _emissive(0xffd27a, 4.5)
	for ci in 4:
		var cx := -float(ci) * 10.6
		_box(train_node, Vector3(9.8, 2.65, 2.6), Vector3(cx, 1.45, 0.0), car_m, false)
		_box(train_node, Vector3(8.8, 0.72, 2.66), Vector3(cx, 1.75, 0.0), train_win, false)
		_box(train_node, Vector3(9.6, 0.14, 2.66), Vector3(cx, 0.65, 0.0), _emissive(0x36b8ff, 1.6), false)
	_box(train_node, Vector3(0.18, 0.5, 1.5), Vector3(4.95, 1.1, 0.0), train_head, false)
	train_spark_light = _omni(train_node, 0x78dcff, 9.0, 24.0, Vector3(2.0, 1.5, -2.4), false)

	# ---- Neo-Gotham FOINT CITY Skyline Across the Road (z = 24..95) ----
	var rng := RandomNumberGenerator.new()
	rng.seed = 2099
	var beacon_m := _emissive(0xff2030, 4.2)
	for ti in 26:
		var tx := -68.0 + float(ti) * 5.6 + (rng.randf() - 0.5) * 2.2
		var tz := 26.0 + rng.randf() * 44.0
		var tw := 4.5 + rng.randf() * 6.5
		var th := 22.0 + rng.randf() * 44.0
		var td := 5.0 + rng.randf() * 7.0
		_box(station_root, Vector3(tw, th, td), Vector3(tx, th * 0.5 - 2.0, tz), bldg_m, false)
		# Crisp horizontal cyan/blue-white window strips (10% light rule)
		var strips := rng.randi_range(3, 8)
		var sm := win_cyan if rng.randf() < 0.65 else (win_blue if rng.randf() < 0.85 else win_amber)
		for si in strips:
			var sy := 8.0 + rng.randf() * (th - 11.0)
			_box(station_root, Vector3(tw * 0.84, 0.36, 0.12), Vector3(tx, sy, tz - td * 0.5 - 0.05), sm, false)
		if th > 38.0:
			var bc := _box(station_root, Vector3(0.45, 0.45, 0.45), Vector3(tx, th - 1.5, tz), beacon_m, false)
			station_beacons.append(bc)

	# ---- The bus: comes down the kerb from +X, stops with its doorway at the bench (BUS_STOP_X), leaves toward -X ----
	bus_a1 = _spawn_stage_bus(station_root, true, 1.0)
	bus_a1.root.rotation.y = -PI * 0.5      # its nose to -X, its doorway to the pavement
	bus_a1.root.position = Vector3(42.0, 0.0, BUS_LANE_Z)

	# Heavy Rain Curtain (masked under shelter roof)
	var r1 := _make_rain_mesh(station_root, 1800, Vector4(-2.25, -3.25, 2.25, -1.15), 2.72, 0.0)
	station_rain = r1[0]
	station_rain_mat = r1[1]


# ==============================================================================
# SET 2A: Moody Rainy Bus Interior Ride
# ==============================================================================

func _build_bus_ride() -> void:
	bus_ride_root = Node3D.new()
	bus_ride_root.name = "Act2A_BusRide"
	root.add_child(bus_ride_root)

	# The saloon is the stage bus itself, the one that pulled up at the stop (2026-12-02: it was a box room with three slabs for seats). It heads +X here and Prog has
	# the window seat of the fourth row on its far side, so the set's own frame is unchanged: he sits at x = 0.05, z = -0.32 facing +X, floor at y = 0, glass on -Z.
	bus_ride = _spawn_stage_bus(bus_ride_root, false, 0.55)
	bus_ride.root.rotation.y = PI * 0.5
	bus_ride.root.position = Vector3(0.05 - RIDE_SEAT.y, -BUS_FLOOR, -0.32 + RIDE_SEAT.x)

	# Animated rain-streaked bus window glass
	ride_window_mat = ShaderMaterial.new()
	ride_window_mat.shader = load("res://cutscenes/opening_intro/opening_window_rain.gdshader")
	var wq := QuadMesh.new()
	wq.size = Vector2(6.6, 1.06)
	var wmi := MeshInstance3D.new()
	wmi.mesh = wq
	wmi.material_override = ride_window_mat
	wmi.position = Vector3(0.0, 1.78 - BUS_FLOOR, -0.32 + RIDE_SEAT.x - 1.19)      # inside the wall's thickness, so it shows through the window holes only
	wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bus_ride_root.add_child(wmi)

	# Moving passing-streetlight sweep light (the saloon's own tubes are the bus's)
	ride_cabin_light = _omni(bus_ride_root, 0x5c8498, 1.5, 5.5, Vector3(0.0, 2.1, 0.2), false)
	ride_sweep_light = _omni(bus_ride_root, 0x7ad6ff, 4.5, 8.0, Vector3(2.0, 1.6, -1.6), false)

	# Scrolling Neo-Gotham skyline outside window (-Z)
	ride_scroll_a = Node3D.new()
	ride_scroll_b = Node3D.new()
	bus_ride_root.add_child(ride_scroll_a)
	bus_ride_root.add_child(ride_scroll_b)
	var bldg_m := _mat(0x090712, 0.9, 0.0, 0.1)
	var wc := _emissive(0x3ad0ff, 2.2)
	var wa := _emissive(0xff9b38, 2.0)
	var wp := _emissive(0x9a6cff, 1.8)
	for pass_i in 2:
		var holder := ride_scroll_a if pass_i == 0 else ride_scroll_b
		holder.position.x = float(pass_i) * 48.0
		var r := RandomNumberGenerator.new()
		r.seed = 771
		for bi in 14:
			var bx := -24.0 + float(bi) * 3.5
			var bz := -7.5 - r.randf() * 14.0
			var bh := 10.0 + r.randf() * 20.0
			var bw := 2.4 + r.randf() * 2.4
			_box(holder, Vector3(bw, bh, 3.0), Vector3(bx, bh * 0.5 - 3.0, bz), bldg_m, false)
			var wm := wc if r.randf() < 0.6 else (wa if r.randf() < 0.8 else wp)
			for si in 4:
				_box(holder, Vector3(bw * 0.78, 0.28, 0.08), Vector3(bx, -0.5 + float(si) * 2.2 + r.randf() * 1.2, bz + 1.54), wm, false)
			if bi % 3 == 0:
				_box(holder, Vector3(0.22, 0.22, 0.22), Vector3(bx, 3.8, -3.5), wa if bi % 6 == 0 else wc, false)


# ==============================================================================
# SET 2B & 2C: Rainy Street, Nameless Grimy Apartment Exterior & Dingy Lobby
# (STRICTLY NO BUILDING NAME OR SIGN VISIBLE ANYWHERE)
# ==============================================================================

func _build_street_and_lobby() -> void:
	street_lobby_root = Node3D.new()
	street_lobby_root.name = "Act2BC_StreetLobby"
	root.add_child(street_lobby_root)

	var road_m := _mat(0x0a0912, 0.17, 0.06, 0.82)
	var walk_m := _mat(0x16141e, 0.26, 0.0, 0.55)
	var brick_m := _mat(0x1f191d, 0.92, 0.0, 0.12)
	var concrete_m := _mat(0x28252b, 0.88, 0.0, 0.16)
	var rust_m := _mat(0x2c1d17, 0.86, 0.25, 0.2)
	var steel_m := _mat(0x1a1c22, 0.52, 0.45, 0.45)

	# Road & sidewalk outside building (entry steps at z = -2.2..-3.8, building front wall at z = -3.8)
	_box(street_lobby_root, Vector3(90.0, 0.2, 22.0), Vector3(0.0, -0.1, 11.0), road_m, false)
	_box(street_lobby_root, Vector3(90.0, 0.3, 6.0), Vector3(0.0, 0.0, -1.8), walk_m, false)
	_box(street_lobby_root, Vector3(90.0, 0.17, 0.24), Vector3(0.0, 0.075, 1.15), concrete_m, false)

	# The bus that has just let Prog off, pulling away along the kerb (heading -X, its doorway to the pavement)
	bus_a2 = _spawn_stage_bus(street_lobby_root, false, 1.0)
	bus_a2.root.rotation.y = -PI * 0.5
	bus_a2.root.position = Vector3(BUS_DOOR_Z, 0.0, STREET_BUS_Z)

	# ---- Nameless Grimy High-Rise Tenement Facade (z = -3.8, NO SIGN / NO NAME) ----
	# Left wall, right wall, and upper stories framing the entry doorway (door opening x = -0.85..0.85, y = 0.55..2.85)
	_box(street_lobby_root, Vector3(11.0, 32.0, 1.2), Vector3(-6.35, 16.0, -4.4), brick_m)
	_box(street_lobby_root, Vector3(11.0, 32.0, 1.2), Vector3(6.35, 16.0, -4.4), brick_m)
	_box(street_lobby_root, Vector3(24.0, 29.2, 1.2), Vector3(0.0, 17.45, -4.4), brick_m)
	# Heavy chipped stone cornice bands & fire-escape silhouettes (pure tenement grit, zero text)
	for fl in range(1, 8):
		var fy := 3.6 + float(fl) * 3.4
		_box(street_lobby_root, Vector3(22.4, 0.22, 0.25), Vector3(0.0, fy, -3.72), concrete_m, false)
		for wx: float in [-8.0, -4.5, 0.0, 4.5, 8.0]:
			var lit := ((fl * 5 + int(absf(wx))) % 4) == 1
			var wm: Material = _emissive(0xc89a56, 0.65) if lit else _mat(0x0c0e16, 0.2, 0.0, 0.6)
			_box(street_lobby_root, Vector3(1.5, 1.85, 0.12), Vector3(wx, fy + 1.4, -3.76), wm, false)
	# Flanking neighboring dark tenement blocks so the street feels boxed in
	_box(street_lobby_root, Vector3(20.0, 28.0, 12.0), Vector3(-22.0, 14.0, -8.5), _mat(0x110e18, 0.92), false)
	_box(street_lobby_root, Vector3(20.0, 34.0, 12.0), Vector3(22.0, 17.0, -8.5), _mat(0x100d17, 0.92), false)

	# Chipped concrete entry steps + rusted bent handrails
	_box(street_lobby_root, Vector3(3.4, 0.2, 1.4), Vector3(0.0, 0.25, -2.65), concrete_m)
	_box(street_lobby_root, Vector3(3.4, 0.4, 1.1), Vector3(0.0, 0.35, -3.35), concrete_m)
	for rx: float in [-1.55, 1.55]:
		_cyl(street_lobby_root, 0.03, 0.03, 0.95, Vector3(rx, 0.85, -2.1), rust_m, 6)
		_cyl(street_lobby_root, 0.03, 0.03, 0.95, Vector3(rx, 1.0, -3.6), rust_m, 6)
		var rail := _cyl(street_lobby_root, 0.028, 0.028, 1.65, Vector3(rx, 1.38, -2.85), rust_m, 6)
		rail.rotation.x = PI * 0.5 - 0.14

	# Stained sagging rain awning (NO lettering!) + bare caged yellow-green bulkhead lamp
	var awning := _box(street_lobby_root, Vector3(3.8, 0.14, 2.2), Vector3(0.0, 3.18, -2.8), rust_m)
	awning.rotation.x = 0.11
	_box(street_lobby_root, Vector3(0.28, 0.18, 0.14), Vector3(0.0, 2.95, -3.72), steel_m, false)
	entry_lamp_mat = _emissive(0xdae898, 2.6)
	_box(street_lobby_root, Vector3(0.22, 0.12, 0.12), Vector3(0.0, 2.92, -3.66), entry_lamp_mat, false)
	entry_lamp_light = _omni(street_lobby_root, 0xd4e68e, 4.2, 10.5, Vector3(0.0, 2.75, -2.9), true)
	# Streetlamp left of building throwing cold cyan-violet rain light
	_cyl(street_lobby_root, 0.07, 0.09, 6.0, Vector3(-7.4, 3.15, 0.4), steel_m, 8, false)
	_omni(street_lobby_root, 0x86b0ff, 5.2, 18.0, Vector3(-6.4, 5.2, 1.2), false)

	# Overflowing wet trash bin & damp trash bags left of steps; blank dented buzzer plate right of door
	_cyl(street_lobby_root, 0.3, 0.26, 0.88, Vector3(-2.6, 0.15 + 0.44, -3.05), rust_m, 10)
	_box(street_lobby_root, Vector3(0.45, 0.32, 0.4), Vector3(-3.15, 0.31, -2.9), _mat(0x121418, 0.35), false)
	_box(street_lobby_root, Vector3(0.24, 0.46, 0.04), Vector3(1.18, 1.65, -3.77), _mat(0x464038, 0.55, 0.5), false)

	# Heavy wired-glass entry door (pivots open from left hinge x = -0.82)
	entry_door_pivot = Node3D.new()
	entry_door_pivot.position = ENTRY_HINGE
	street_lobby_root.add_child(entry_door_pivot)
	_box(entry_door_pivot, Vector3(1.64, 0.95, 0.07), Vector3(0.82, 0.475, 0.0), steel_m)
	_box(entry_door_pivot, Vector3(0.14, 1.35, 0.07), Vector3(0.07, 1.625, 0.0), steel_m)
	_box(entry_door_pivot, Vector3(0.14, 1.35, 0.07), Vector3(1.57, 1.625, 0.0), steel_m)
	_box(entry_door_pivot, Vector3(1.64, 0.16, 0.07), Vector3(0.82, 2.22, 0.0), steel_m)
	_box(entry_door_pivot, Vector3(1.38, 1.22, 0.03), Vector3(0.82, 1.55, 0.0), _glass(0x506055, 0.38, 0.25), false)
	_box(entry_door_pivot, Vector3(0.32, 0.06, 0.12), Vector3(1.32, 1.05, 0.07), _mat(0x766c54, 0.4, 0.6), false)

	# ---- 2C: Dingy Lobby Interior (z = -4.0..-13.8, floor y = 0.55, ceiling y = 3.65) ----
	var lwall_m := _mat(0x4c4a38, 0.92, 0.0, 0.1)      # nicotine olive-mustard plaster
	var lwain_m := _mat(0x2c2822, 0.85, 0.0, 0.15)     # stained dark wainscot
	var lfloor_m := _mat(0x2a2520, 0.42, 0.0, 0.35)    # grimy scuffed linoleum
	var lceil_m := _mat(0x36362e, 0.95, 0.0, 0.05)
	_box(street_lobby_root, Vector3(7.4, 0.1, 10.2), Vector3(0.0, 0.50, -9.0), lfloor_m, false)
	_box(street_lobby_root, Vector3(7.4, 0.12, 10.2), Vector3(0.0, 3.70, -9.0), lceil_m, false)
	_box(street_lobby_root, Vector3(0.16, 3.2, 10.2), Vector3(-3.62, 2.1, -9.0), lwall_m, false)
	_box(street_lobby_root, Vector3(0.16, 3.2, 10.2), Vector3(3.62, 2.1, -9.0), lwall_m, false)
	for wx: float in [-2.28, 2.28]:      # (either side of the lift: it used to run across the doorway, and he walks through there now)
		_box(street_lobby_root, Vector3(2.84, 1.05, 0.04), Vector3(wx, 1.08, -13.92), lwain_m, false)
	_box(street_lobby_root, Vector3(0.04, 1.05, 10.0), Vector3(-3.52, 1.08, -9.0), lwain_m, false)
	# Back wall framing lobby elevator doors (opening x = -0.82..0.82, y = 0.55..2.75)
	# (the wall round the lift and its doors cast shadows: they are what keeps the car's light in until the doors open)
	_box(street_lobby_root, Vector3(2.9, 3.2, 0.2), Vector3(-2.27, 2.1, -14.0), lwall_m)
	_box(street_lobby_root, Vector3(2.9, 3.2, 0.2), Vector3(2.27, 2.1, -14.0), lwall_m)
	_box(street_lobby_root, Vector3(1.8, 0.95, 0.2), Vector3(0.0, 3.22, -14.0), lwall_m)
	# The lift car behind the doors: the same car as the ride's set (_build_elevator), lit, so he walks into a lift (2026-12-02: it was a solid black box
	# he vanished into). Inside x = -1.5..1.5, z = -16.7..-14.12, its floor level with the lobby's.
	var lcar_wood := _mat(0x3b2e22, 0.78, 0.0, 0.2)
	var lcar_steel := _mat(0x363a38, 0.44, 0.55, 0.5)
	var lcar_brass := _mat(0x786238, 0.35, 0.65, 0.6)
	_box(street_lobby_root, Vector3(3.1, 0.1, 2.7), Vector3(0.0, LOBBY_Y - 0.05, -15.45), _mat(0x23201c, 0.72, 0.0, 0.25), false)
	_box(street_lobby_root, Vector3(3.1, 0.1, 2.7), Vector3(0.0, LOBBY_Y + 2.43, -15.45), _mat(0x2e2e28, 0.9, 0.0, 0.1))
	_box(street_lobby_root, Vector3(3.1, 2.48, 0.1), Vector3(0.0, LOBBY_Y + 1.19, -16.75), lcar_wood)
	for sx: float in [-1.0, 1.0]:
		_box(street_lobby_root, Vector3(0.1, 2.48, 2.7), Vector3(1.55 * sx, LOBBY_Y + 1.19, -15.45), lcar_wood)
		_box(street_lobby_root, Vector3(0.78, 2.48, 0.08), Vector3(1.2 * sx, LOBBY_Y + 1.19, -14.16), lcar_steel)
		_cyl(street_lobby_root, 0.025, 0.025, 2.1, Vector3(1.42 * sx, LOBBY_Y + 0.96, -15.45), lcar_brass, 8, false).rotation.x = PI * 0.5
	_cyl(street_lobby_root, 0.025, 0.025, 2.6, Vector3(0.0, LOBBY_Y + 0.96, -16.63), lcar_brass, 8, false).rotation.z = PI * 0.5
	_box(street_lobby_root, Vector3(1.15, 0.05, 0.32), Vector3(0.0, LOBBY_Y + 2.36, -15.2), _emissive(0xd8eca8, 2.4), false)
	lobby_car_light = _omni(street_lobby_root, 0xd4e69a, 2.6, 6.5, Vector3(0.0, LOBBY_Y + 2.2, -15.2), true)
	# Dented steel elevator doors (lobby)
	var edoor_m := _mat(0x3a3d38, 0.48, 0.5, 0.45)
	lobby_elev_door_l = _box(street_lobby_root, Vector3(0.84, 2.22, 0.08), Vector3(-0.42, 1.66, -13.94), edoor_m)
	lobby_elev_door_r = _box(street_lobby_root, Vector3(0.84, 2.22, 0.08), Vector3(0.42, 1.66, -13.94), edoor_m)
	# Dim red floor indicator ("L") & call button
	_box(street_lobby_root, Vector3(0.46, 0.22, 0.06), Vector3(0.0, 2.94, -13.86), _mat(0x141414, 0.5), false)
	var lbl := Label3D.new()
	lbl.text = "L"
	lbl.font_size = 44
	lbl.pixel_size = 0.0036
	lbl.modulate = Color.hex(0xff3b28ff)
	lbl.shaded = false
	lbl.position = Vector3(0.0, 2.94, -13.82)
	street_lobby_root.add_child(lbl)
	lobby_btn_mat = _emissive(0x664020, 0.6)
	_box(street_lobby_root, Vector3(0.14, 0.22, 0.04), Vector3(1.06, 1.56, -13.88), _mat(0x282824, 0.5, 0.5), false)
	_box(street_lobby_root, Vector3(0.05, 0.05, 0.04), Vector3(1.06, 1.56, -13.85), lobby_btn_mat, false)
	lobby_btn_light = _omni(street_lobby_root, 0xffa040, 0.2, 1.5, LOBBY_BTN + Vector3(0.0, 0.0, 0.12), false)      # the button's own glow, on the finger that presses it

	# Lobby flickering ceiling fluorescent lights
	var tube1_m := _emissive(0xd8e8aa, 2.4)
	_box(street_lobby_root, Vector3(1.4, 0.05, 0.16), Vector3(0.0, 3.60, -6.8), tube1_m, false)
	_omni(street_lobby_root, 0xcfdca0, 3.0, 9.5, Vector3(0.0, 3.35, -6.8), false)
	lobby_flick_mat = _emissive(0xd6ecaa, 2.6)
	_box(street_lobby_root, Vector3(1.4, 0.05, 0.16), Vector3(0.0, 3.60, -11.6), lobby_flick_mat, false)
	lobby_flick_light = _omni(street_lobby_root, 0xcce09a, 3.2, 9.5, Vector3(0.0, 3.35, -11.6), false)

	# Leaking ceiling pipe + rusted bucket + animated drop & puddle ripple (left side)
	var pipe := _cyl(street_lobby_root, 0.055, 0.055, 7.5, Vector3(-2.6, 3.38, -8.5), rust_m, 8, false)
	pipe.rotation.x = PI * 0.5
	_cyl(street_lobby_root, 0.24, 0.19, 0.36, Vector3(-2.6, 0.55 + 0.18, -8.8), _mat(0x4a4e50, 0.5, 0.55), 12)
	_cyl(street_lobby_root, 0.21, 0.21, 0.02, Vector3(-2.6, 0.55 + 0.28, -8.8), _mat(0x1c2620, 0.08, 0.1, 0.9), 12, false)
	lobby_drop = _box(street_lobby_root, Vector3(0.022, 0.06, 0.022), Vector3(-2.6, 2.2, -8.8), _emissive(0x9ac0b8, 0.9, 0.75), false)
	lobby_ripple_mat = _emissive(0x9ac4b8, 0.7, 0.45)
	lobby_ripple = _cyl(street_lobby_root, 0.05, 0.05, 0.008, Vector3(-2.6, 0.55 + 0.295, -8.8), lobby_ripple_mat, 14, false)

	# Row of battered mailboxes (left wall)
	_box(street_lobby_root, Vector3(0.24, 1.05, 2.4), Vector3(-3.4, 1.75, -6.5), _mat(0x524c3c, 0.55, 0.45), false)

	# Cracked Plexiglas front-desk cage (right wall, x = +2.35..3.5, z = -7.6..-10.6)
	var desk_m := _mat(0x3a2c20, 0.75, 0.0, 0.2)
	_box(street_lobby_root, Vector3(1.2, 1.05, 3.0), Vector3(2.9, 0.55 + 0.525, -9.1), desk_m)
	_box(street_lobby_root, Vector3(0.05, 1.45, 2.8), Vector3(2.34, 0.55 + 1.78, -9.1), _glass(0x6e7868, 0.34, 0.28), false)
	_box(street_lobby_root, Vector3(0.12, 2.5, 0.12), Vector3(2.34, 0.55 + 1.25, -7.65), steel_m, false)
	_box(street_lobby_root, Vector3(0.12, 2.5, 0.12), Vector3(2.34, 0.55 + 1.25, -10.55), steel_m, false)
	_omni(street_lobby_root, 0x58c474, 2.0, 4.5, Vector3(2.95, 1.85, -9.1), false)      # sickly green desk lamp glow

	# Rain outside the lobby doorway (stops cleanly at awning z = -1.7)
	var r2 := _make_rain_mesh(street_lobby_root, 1500, Vector4(-14.0, -16.0, 14.0, -1.75), 3.3, 0.0)
	street_rain = r2[0]
	street_rain_mat = r2[1]


# ==============================================================================
# SET 3: Claustrophobic Dingy Elevator + Hot-Swappable Hallway Chaos Stage
# ==============================================================================

func _build_elevator() -> void:
	elevator_root = Node3D.new()
	elevator_root.name = "Act3_Elevator"
	root.add_child(elevator_root)

	# Elevator interior: x = -1.5..1.5, y = 0.0..2.38, z = -1.45..1.05. Doors at z = +1.08 facing +Z (hallway), the doorway x = -0.79..0.79.
	# (2026-12-02: the car was 2.3 m by 2.1 m, which cannot hold Prog and the five riders of floors 19 to 22 without them standing in each other.)
	var car_wood := _mat(0x3b2e22, 0.78, 0.0, 0.2)      # scuffed faux-wood laminate
	var car_steel := _mat(0x363a38, 0.44, 0.55, 0.5)
	var car_floor := _mat(0x23201c, 0.72, 0.0, 0.25)
	var car_ceil := _mat(0x2e2e28, 0.9, 0.0, 0.1)
	var brass_m := _mat(0x786238, 0.35, 0.65, 0.6)

	_box(elevator_root, Vector3(3.12, 0.12, 2.64), Vector3(0.0, -0.06, -0.2), car_floor, false)
	_box(elevator_root, Vector3(3.12, 0.12, 2.64), Vector3(0.0, 2.44, -0.2), car_ceil, false)
	_box(elevator_root, Vector3(3.12, 2.44, 0.12), Vector3(0.0, 1.22, -1.51), car_wood, false)       # back wall behind Prog
	_box(elevator_root, Vector3(0.12, 2.44, 2.64), Vector3(-1.56, 1.22, -0.2), car_wood, false)      # left wall
	_box(elevator_root, Vector3(0.12, 2.44, 2.64), Vector3(1.56, 1.22, -0.2), car_wood, false)       # right wall
	# Scratched brass handrails on back & side walls
	_cyl(elevator_root, 0.025, 0.025, 2.6, Vector3(0.0, 0.96, -1.38), brass_m, 8, false).rotation.z = PI * 0.5
	_cyl(elevator_root, 0.025, 0.025, 2.1, Vector3(-1.42, 0.96, -0.25), brass_m, 8, false).rotation.x = PI * 0.5
	_cyl(elevator_root, 0.025, 0.025, 2.1, Vector3(1.42, 0.96, -0.25), brass_m, 8, false).rotation.x = PI * 0.5
	# Dirty steel front returns either side of the doorway (the open doors slide into them) + front header
	_box(elevator_root, Vector3(0.83, 2.44, 0.16), Vector3(-1.205, 1.22, 1.08), car_steel, false)
	_box(elevator_root, Vector3(0.83, 2.44, 0.16), Vector3(1.205, 1.22, 1.08), car_steel, false)
	_box(elevator_root, Vector3(3.12, 0.34, 0.18), Vector3(0.0, 2.28, 1.08), car_steel, false)

	# Glowing elevator button panel (right front jamb, facing -X & -Z)
	_box(elevator_root, Vector3(0.22, 0.78, 0.05), Vector3(0.96, 1.28, 0.98), _mat(0x222526, 0.45, 0.6), false)
	elev_btn_mats.clear()
	for bi in 9:
		var bm := _emissive(0x4a3418, 0.45)
		elev_btn_mats.append(bm)
		var col := bi % 2
		var row := bi / 2
		_box(elevator_root, Vector3(0.045, 0.045, 0.03), Vector3(0.91 + float(col) * 0.085, 1.0 + float(row) * 0.11, 0.95), bm, false)

	# Sliding rusty steel elevator doors (at z = +1.10; open by sliding X to -1.16 / +1.16)
	var door_m := _mat(0x40443e, 0.46, 0.52, 0.45)
	elev_door_l = _box(elevator_root, Vector3(0.84, 2.16, 0.07), Vector3(-0.42, 1.08, 1.10), door_m, false)
	elev_door_r = _box(elevator_root, Vector3(0.84, 2.16, 0.07), Vector3(0.42, 1.08, 1.10), door_m, false)

	# Organic green alien slime splatter cluster on right doorframe (appears on Floor 19!)
	var goo_m := _emissive(0x2eb838, 0.55, 0.82)
	goo_m.roughness = 0.12
	var goo_root := Node3D.new()
	goo_root.position = Vector3(0.92, 1.46, 1.27)
	goo_root.visible = false
	elevator_root.add_child(goo_root)
	var goo_main := _cyl(goo_root, 0.10, 0.08, 0.02, Vector3.ZERO, goo_m, 10, false)
	goo_main.rotation.x = PI * 0.5
	for gd: Array in [[0.06, -0.09, 0.045, 0.13], [-0.05, -0.14, 0.035, 0.18], [0.02, 0.07, 0.05, 0.07], [-0.07, 0.03, 0.04, 0.05]]:
		var b := _cyl(goo_root, float(gd[2]), float(gd[2]) * 0.65, float(gd[3]), Vector3(float(gd[0]), float(gd[1]), 0.005), goo_m, 8, false)
		b.scale.z = 0.28
	elev_goo_splat = goo_root

	# Cracked flickering fluorescent light panel in elevator ceiling
	elev_tube_mat = _emissive(0xd8eca8, 2.4)
	_box(elevator_root, Vector3(1.15, 0.05, 0.32), Vector3(0.0, 2.36, -0.05), elev_tube_mat, false)
	elev_tube_light = _omni(elevator_root, 0xd4e69a, 2.2, 5.2, Vector3(0.0, 2.22, -0.05), true)

	# Live numeric floor indicator above the hallway side of the elevator doors (placed cleanly below letterbox bar)
	_box(elevator_root, Vector3(0.54, 0.24, 0.08), Vector3(0.0, 2.24, 1.21), _mat(0x101010, 0.4), false)
	elev_floor_label = Label3D.new()
	elev_floor_label.text = "01"
	elev_floor_label.font_size = 52
	elev_floor_label.pixel_size = 0.0034
	elev_floor_label.modulate = Color.hex(0xff5228ff)
	elev_floor_label.shaded = false
	elev_floor_label.position = Vector3(0.0, 2.24, 1.26)
	elevator_root.add_child(elev_floor_label)

	# ---- Modular Hallway Outside Elevator (z = +1.20 .. +5.40, width x = -5.5 .. +5.5) ----
	hall_wall_mat = _mat(0x4e4a3a, 0.92, 0.0, 0.1)
	var hfloor_m := _mat(0x2c241d, 0.88, 0.0, 0.15)
	var hceil_m := _mat(0x34342d, 0.95, 0.0, 0.05)
	var hdoor_m := _mat(0x3e2618, 0.82, 0.0, 0.18)
	_box(elevator_root, Vector3(12.0, 0.12, 4.4), Vector3(0.0, -0.06, 3.35), hfloor_m, false)
	_box(elevator_root, Vector3(12.0, 0.12, 4.4), Vector3(0.0, 2.74, 3.35), hceil_m, false)
	# Elevator wall face flanking the shaft opening (x = -5.5..-1.15 and +1.15..+5.5)
	_box(elevator_root, Vector3(4.5, 2.8, 0.16), Vector3(-3.38, 1.4, 1.18), hall_wall_mat, false)
	_box(elevator_root, Vector3(4.5, 2.8, 0.16), Vector3(3.38, 1.4, 1.18), hall_wall_mat, false)
	_box(elevator_root, Vector3(2.4, 0.42, 0.16), Vector3(0.0, 2.58, 1.18), hall_wall_mat, false)
	# Far corridor end walls (left/right) and opposite wall behind camera
	_box(elevator_root, Vector3(0.16, 2.8, 4.6), Vector3(-5.5, 1.4, 3.35), hall_wall_mat, false)
	_box(elevator_root, Vector3(0.16, 2.8, 4.6), Vector3(5.5, 1.4, 3.35), hall_wall_mat, false)
	_box(elevator_root, Vector3(12.0, 2.8, 0.16), Vector3(0.0, 1.4, 5.5), hall_wall_mat, false)
	# Neighbor apartment doors flanking the elevator on the hallway wall
	for dx: float in [-3.1, 3.1]:
		_box(elevator_root, Vector3(1.02, 2.12, 0.06), Vector3(dx, 1.06, 1.28), hdoor_m, false)
		_box(elevator_root, Vector3(0.14, 0.09, 0.02), Vector3(dx, 1.72, 1.32), brass_m, false)
	# Corridor lights (recolored instantaneously per floor!)
	hall_light_a = _omni(elevator_root, 0xffd29a, 3.8, 11.0, Vector3(-1.4, 2.45, 2.6), false)
	hall_light_b = _omni(elevator_root, 0xffe2b0, 3.4, 11.0, Vector3(1.6, 2.45, 2.7), false)

	# ---- Per-Floor Modular Hallway Props & Chaos FX (toggled 0 ms while doors are closed) ----
	_build_hallway_fx()


func _build_hallway_fx() -> void:
	# Floor 3: writhing fleshy meat-vine spilling out of right apartment doorway + wall mailbox
	var f3 := Node3D.new()
	elevator_root.add_child(f3)
	hall_fx_groups[3] = f3
	_box(f3, Vector3(0.36, 0.45, 0.16), Vector3(-2.15, 1.45, 1.34), _mat(0x524c3e, 0.5, 0.5), false)
	hall_meat_vine = Node3D.new()
	hall_meat_vine.position = Vector3(2.4, 0.35, 1.55)
	f3.add_child(hall_meat_vine)
	var flesh_m := _mat(0x8a2c3c, 0.25, 0.0, 0.7)
	for vi in 5:
		var seg := _cyl(hall_meat_vine, 0.09 - float(vi) * 0.012, 0.11 - float(vi) * 0.012, 0.38, Vector3(-float(vi) * 0.22, sin(float(vi) * 0.8) * 0.16, float(vi) * 0.18), flesh_m, 8, false)
		seg.rotation = Vector3(0.35, 0.2 * float(vi), 0.9)

	# Floor 7: sparking snapped robot walker leg & blue electrical bursts
	var f7 := Node3D.new()
	elevator_root.add_child(f7)
	hall_fx_groups[7] = f7
	var leg := _cyl(f7, 0.03, 0.04, 0.45, Vector3(1.35, 0.06, 2.45), _mat(0x2a2e38, 0.4, 0.6), 8, false)
	leg.rotation.z = PI * 0.46
	for si in 8:
		var sp := _box(f7, Vector3(0.05, 0.18, 0.05), Vector3(1.15 + float(si - 4) * 0.12, 0.35 + float(si % 3) * 0.22, 2.35), _emissive(0x74e6ff, 4.2), false)
		hall_sparks.append(sp)

	# Floor 15: laser scorch & live plasma beam across corridor wall
	var f15 := Node3D.new()
	elevator_root.add_child(f15)
	hall_fx_groups[15] = f15
	hall_laser_beam = _cyl(f15, 0.032, 0.032, 4.2, Vector3(-1.2, 1.35, 2.15), _emissive(0xff5224, 5.0), 8, false)
	hall_laser_beam.rotation = Vector3(0.18, 0.25, PI * 0.46)
	_box(f15, Vector3(0.55, 0.55, 0.04), Vector3(-2.4, 1.55, 1.28), _emissive(0xff4418, 2.2, 0.7), false)

	# Floor 19: glowing magenta cult ritual sigil ring on carpet + green slime blobs
	var f19 := Node3D.new()
	elevator_root.add_child(f19)
	hall_fx_groups[19] = f19
	hall_cult_ring = _cyl(f19, 1.25, 1.25, 0.02, Vector3(0.3, 0.02, 2.55), _emissive(0xd832ff, 3.2, 0.62), 20, false)
	_box(f19, Vector3(0.5, 0.04, 0.45), Vector3(0.85, 0.03, 2.1), _emissive(0x52ff4a, 1.6, 0.85), false)

	# Floor 22: red emergency smoke clouds & flashing beacon
	var f22 := Node3D.new()
	elevator_root.add_child(f22)
	hall_fx_groups[22] = f22
	var smoke_m := _emissive(0x461014, 0.5, 0.32)
	for smi in 6:
		_box(f22, Vector3(1.4, 0.9, 0.6), Vector3(-2.5 + float(smi) * 1.0, 0.55 + float(smi % 2) * 0.7, 2.3 + float(smi % 3) * 0.35), smoke_m, false)

	# Floor 25: ceiling plasma blast + sharp jagged electrical sparks
	var f25 := Node3D.new()
	elevator_root.add_child(f25)
	hall_fx_groups[25] = f25
	var bbeam := _cyl(f25, 0.06, 0.03, 2.4, Vector3(1.25, 1.75, 2.5), _emissive(0x46f0ff, 3.8), 10, false)
	bbeam.rotation = Vector3(-0.2, 0.0, 0.42)
	for fi in 6:
		var fl := _box(f25, Vector3(0.04, 0.26, 0.04), Vector3(-1.35 + float(fi) * 0.55, 0.9 + float(fi % 3) * 0.45, 2.25), _emissive(0xff8a24 if fi % 2 == 0 else 0x56f0ff, 3.2), false)
		hall_sparks.append(fl)

	# Floor 26: roaring purple plasma flame tongues flanking both sides of the hallway!
	var f26 := Node3D.new()
	elevator_root.add_child(f26)
	hall_fx_groups[26] = f26
	var fire_a := _emissive(0xb424ff, 3.4, 0.82)
	var fire_b := _emissive(0xff42e0, 3.6, 0.76)
	var fire_core := _emissive(0xffd0ff, 4.0, 0.88)
	for pfi in 16:
		var side := -1.0 if pfi < 8 else 1.0
		var k := pfi % 8
		var fx := side * (1.28 + float(k) * 0.36)
		var fz := 1.48 + float(k % 3) * 0.52
		var fh := 0.95 + float((k * 3) % 5) * 0.34
		var fr := 0.22 + float(k % 3) * 0.07
		var fm := fire_core if k == 2 else (fire_a if k % 2 == 0 else fire_b)
		var fl := _cyl(f26, 0.02, fr, fh, Vector3(fx, fh * 0.48, fz), fm, 7, false)
		fl.rotation.z = side * (0.12 - float(k % 3) * 0.06)
		hall_flames.append(fl)

	set_hallway_floor(3)


## Floor 28's corridor outside Prog's own front door (2026-12-02: he is seen opening it; the door used to open by itself onto a blue void). It stands against
## the real apartment's outer wall and the door in it is the level's own, so the shot from out here and the one from inside are the same door. The box is
## AptWakeup's "outside hallway" (only built when that cutscene plays), made long enough to look down: floor at 0, 2.2 m across, neighbours' doors opposite.
func _build_apt_hall() -> void:
	apt_hall_root = Node3D.new()
	apt_hall_root.name = "Act4_AptHall"
	root.add_child(apt_hall_root)
	var fz := APT_WALL_Z
	var wall_m := _mat(0x5a5a46, 0.92, 0.0, 0.1)
	var floor_m := _mat(0x3a3128, 0.88, 0.0, 0.15)
	var ceil_m := _mat(0x40403a, 0.95, 0.0, 0.05)
	var door_m := _mat(0x4a2a1a, 0.82, 0.0, 0.18)
	var brass_m := _mat(0xb8a060, 0.4, 0.6, 0.5)
	_box(apt_hall_root, Vector3(11.0, 0.1, 2.3), Vector3(-0.5, -0.05, fz + 1.1), floor_m, false)
	_box(apt_hall_root, Vector3(11.0, 0.1, 2.3), Vector3(-0.5, 2.62, fz + 1.1), ceil_m, false)
	_box(apt_hall_root, Vector3(11.0, 2.7, 0.1), Vector3(-0.5, 1.3, fz + 2.25), wall_m, false)
	_box(apt_hall_root, Vector3(0.1, 2.7, 2.3), Vector3(-6.0, 1.3, fz + 1.1), wall_m, false)
	_box(apt_hall_root, Vector3(0.1, 2.7, 2.3), Vector3(5.0, 1.3, fz + 1.1), wall_m, false)
	_box(apt_hall_root, Vector3(11.0, 0.12, 0.03), Vector3(-0.5, 0.06, fz + 2.19), door_m, false)      # the skirting
	for dx: float in [-1.9, 2.3]:
		_box(apt_hall_root, Vector3(0.95, 2.05, 0.05), Vector3(dx, 1.025, fz + 2.18), door_m, false)      # the neighbours' doors and their number plates
		_box(apt_hall_root, Vector3(0.12, 0.1, 0.02), Vector3(dx, 1.7, fz + 2.15), brass_m, false)
		_box(apt_hall_root, Vector3(0.05, 0.05, 0.06), Vector3(dx - 0.36, 1.0, fz + 2.13), brass_m, false)
	# His own side of the corridor is the level's wall, bare plaster out here: it gets the corridor's paint, left open round his door and its frame
	# (x = -1.52..-0.38, up to 2.15), and both sides get a dark dado, so the two walls are one corridor.
	var dado_m := _mat(0x34382c, 0.8, 0.0, 0.15)
	for seg: Vector2 in [Vector2(-6.0, -1.52), Vector2(-0.38, 5.0)]:
		var sw := seg.y - seg.x
		var sc := (seg.x + seg.y) * 0.5
		_box(apt_hall_root, Vector3(sw, 2.62, 0.02), Vector3(sc, 1.31, fz + 0.012), wall_m, false)
		_box(apt_hall_root, Vector3(sw, 1.0, 0.03), Vector3(sc, 0.5, fz + 0.03), dado_m, false)
		_box(apt_hall_root, Vector3(sw, 0.05, 0.05), Vector3(sc, 1.02, fz + 0.04), door_m, false)
	_box(apt_hall_root, Vector3(1.14, 0.47, 0.02), Vector3(-0.95, 2.385, fz + 0.012), wall_m, false)
	_box(apt_hall_root, Vector3(11.0, 1.0, 0.03), Vector3(-0.5, 0.5, fz + 2.185), dado_m, false)
	_box(apt_hall_root, Vector3(11.0, 0.05, 0.05), Vector3(-0.5, 1.02, fz + 2.17), door_m, false)
	_box(apt_hall_root, Vector3(0.12, 0.1, 0.02), Vector3(-0.2, 1.62, fz + 0.03), brass_m, false)      # his number plate
	_box(apt_hall_root, Vector3(0.82, 0.02, 0.5), Vector3(-0.95, 0.01, fz + 0.36), _mat(0x2a221c, 0.95), false)      # ... and his doormat
	apt_hall_tube_mat = _emissive(0xe8f0c8, 2.2)
	_box(apt_hall_root, Vector3(1.1, 0.04, 0.1), Vector3(-0.1, 2.55, fz + 1.15), apt_hall_tube_mat, false)
	apt_hall_light = _omni(apt_hall_root, 0xd8e8b0, 1.5, 7.0, Vector3(-0.1, 2.3, fz + 1.15), true)


## Instant 0 ms swap of hallway lighting & chaos props while elevator doors are shut.
func set_hallway_floor(floor_num: int) -> void:
	elev_floor_label.text = "%02d" % floor_num
	for k: int in hall_fx_groups:
		(hall_fx_groups[k] as Node3D).visible = (k == floor_num)
	# Light up active elevator panel button
	const FLOORS := [3, 7, 11, 15, 19, 22, 25, 26, 28]
	var fi := FLOORS.find(floor_num)
	for i in elev_btn_mats.size():
		var lit := i >= fi and fi >= 0
		elev_btn_mats[i].emission = Color.hex(0xffa638ff if lit else 0x3a2610ff)
		elev_btn_mats[i].emission_energy_multiplier = 2.4 if i == fi else (1.1 if lit else 0.25)
	elev_goo_splat.visible = floor_num >= 19
	match floor_num:
		3:
			_set_hall_lights(0xffc988, 2.8, 0xffe0a8, 2.4)
		7:
			_set_hall_lights(0x88d4ff, 3.2, 0xd8ecff, 2.8)
		11:
			_set_hall_lights(0xbce874, 3.0, 0xffe48c, 2.6)
		15:
			_set_hall_lights(0x66c4ff, 3.0, 0xff6b2e, 3.4)
		19:
			_set_hall_lights(0xd438ff, 3.8, 0x48ff62, 2.8)
		22:
			_set_hall_lights(0xff2824, 4.2, 0xff5a32, 3.4)
		25:
			_set_hall_lights(0x46ecff, 4.0, 0xff9a2e, 3.8)
		26:
			_set_hall_lights(0xc832ff, 4.6, 0xff46df, 4.2)
		_:      # Floor 28: sickly dim dead-silent hallway matching AptWakeup
			_set_hall_lights(0xc8d898, 1.6, 0x9aa87a, 1.2)


func _set_hall_lights(ca: int, ea: float, cb: int, eb: float) -> void:
	hall_light_a.light_color = Color.hex((ca << 8) | 0xff)
	hall_light_a.light_energy = ea
	hall_light_b.light_color = Color.hex((cb << 8) | 0xff)
	hall_light_b.light_energy = eb


## Per-frame lightweight prop animation (flickering tubes, sliding rain, plasma flames, drip).
func tick(t: float, dt: float, active_stage: StringName, elev_floor: int) -> void:
	if active_stage == &"station":
		var flick := 0.28 if (sin(t * 2.3) > 0.92 and sin(t * 37.0) > 0.3) else 1.0
		shelter_light.light_energy = 3.8 * flick
		shelter_tube_mat.emission_energy_multiplier = 2.6 * flick
		var blink := fmod(t, 1.9) < 0.7
		for b: MeshInstance3D in station_beacons:
			b.visible = blink
	elif active_stage == &"bus_ride":
		ride_window_mat.set_shader_parameter(&"u_time", t)
		var sw := fmod(t * 0.72, 1.0)
		ride_window_mat.set_shader_parameter(&"sweep", sw)
		var scroll := fmod(t * 14.5, 48.0)
		ride_scroll_a.position.x = -scroll
		ride_scroll_b.position.x = 48.0 - scroll
		# Rhythmic streetlight sweep across Prog's face
		var pulse := exp(-pow((sw - 0.5) * 4.5, 2.0))
		var warm := fmod(floorf(t * 0.72), 3.0) == 1.0
		ride_sweep_light.light_color = Color.hex(0xffb45aff if warm else 0x6cd2ffff)
		ride_sweep_light.light_energy = 1.2 + 5.8 * pulse
		ride_sweep_light.position.x = lerpf(3.2, -3.2, sw)
	elif active_stage == &"street_lobby":
		var fl := 0.16 if (sin(t * 3.1) > 0.88 and sin(t * 43.0) > 0.2) else 1.0
		lobby_flick_light.light_energy = 3.2 * fl
		lobby_flick_mat.emission_energy_multiplier = 2.6 * fl
		var ef := 0.35 if (sin(t * 1.7) > 0.94 and sin(t * 29.0) > 0.4) else 1.0
		entry_lamp_light.light_energy = 4.2 * ef
		entry_lamp_mat.emission_energy_multiplier = 2.6 * ef
		# Lobby leaking pipe drip cycle (1.4s loop)
		var ph := fmod(t, 1.4)
		if ph < 0.72:
			var u := ph / 0.72
			lobby_drop.visible = true
			lobby_drop.position.y = lerpf(3.32, 0.84, u * u)
			lobby_ripple.visible = false
		else:
			lobby_drop.visible = false
			var ru := (ph - 0.72) / 0.68
			lobby_ripple.visible = true
			lobby_ripple.scale = Vector3(1.0 + ru * 3.2, 1.0, 1.0 + ru * 3.2)
			lobby_ripple_mat.albedo_color.a = 0.5 * (1.0 - ru)
	elif active_stage == &"elevator":
		var tube_fl := 0.32 if (sin(t * 4.2) > 0.91 and sin(t * 53.0) > 0.25) else (0.94 + 0.06 * sin(t * 19.0))
		elev_tube_light.light_energy = (1.5 if elev_floor == 28 else 2.2) * tube_fl
		elev_tube_mat.emission_energy_multiplier = (1.4 if elev_floor == 28 else 2.2) * tube_fl
		if elev_floor == 3 and hall_meat_vine != null:
			hall_meat_vine.rotation.z = sin(t * 3.8) * 0.16
			hall_meat_vine.scale.y = 1.0 + sin(t * 5.2) * 0.08
		elif elev_floor == 7 or elev_floor == 25:
			for i in hall_sparks.size():
				var s := hall_sparks[i]
				s.visible = sin(t * 41.0 + float(i) * 2.3) > -0.15
				s.rotation.z = t * 8.0 + float(i)
		elif elev_floor == 15 and hall_laser_beam != null:
			hall_laser_beam.visible = sin(t * 28.0) > -0.2
		elif elev_floor == 19 and hall_cult_ring != null:
			hall_cult_ring.rotation.y = t * 2.8
			hall_light_a.light_energy = 3.2 + 3.0 * absf(sin(t * 9.0))
		elif elev_floor == 22:
			var strobe := 1.0 if fmod(t * 6.5, 1.0) < 0.5 else 0.15
			hall_light_a.light_energy = 4.2 * strobe
			hall_light_b.light_energy = 3.4 * (1.15 - strobe)
		elif elev_floor == 26:
			for i in hall_flames.size():
				var fl := hall_flames[i]
				var flick := 0.78 + 0.42 * absf(sin(t * 14.0 + float(i) * 1.9))
				fl.scale = Vector3(0.9 + 0.18 * sin(t * 11.0 + float(i)), flick, 0.9 + 0.18 * cos(t * 13.0 + float(i)))
			hall_light_a.light_energy = 4.2 + 1.4 * sin(t * 17.0)
			hall_light_b.light_energy = 3.8 + 1.4 * cos(t * 15.0)
		elif elev_floor == 28:
			var d_fl := 0.25 if (sin(t * 1.9) > 0.93 and sin(t * 31.0) > 0.3) else 1.0
			hall_light_a.light_energy = 1.9 * d_fl
			hall_light_b.light_energy = 1.3 * d_fl
	var _unused := dt
