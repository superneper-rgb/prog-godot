class_name SkyLook
extends RefCounted
## The SkySphere's palette and shared materials. Neo-Gotham (user, 2026-11-21: the derelict rust-and-sodium sphere had "nothing neo goth
## about it"): the Batman Beyond frames in F:/prog-godot-cache/neo_gotham_references.zip are the judge. 60% near-black violet mass, 30% the
## magenta-violet sky and the haze carrying it, 10% light: cyan and blue-white windows in strips, red beacons on the tops, amber the
## exception. Every colour below is a DISPLAY colour (what the frame should show); the painted shaders take them as they are
## (sky_dome_sky.gdshaderinc), lit materials get them as albedo. Everything here is made once at level load and shared.
## (2026-11-18 to 11-21 this was rust, grime and wet steel under sodium floods; the old names stay because the track's scripts use them.)

# --- the sky (picked off the references' skies: 1.png and 5.png for the dark end, 3.png for the horizon)
const SKY_ZENITH := Color(0.06, 0.02, 0.16)
const SKY_MID := Color(0.25, 0.07, 0.37)
const SKY_HORIZON := Color(0.64, 0.28, 0.7)
const SKY_LOW := Color(0.2, 0.08, 0.3)           # under the horizon: the megacity below the sphere, in its haze
const HAZE := Color(0.17, 0.115, 0.33)           # the level's fog: the blue-violet the references' far towers are (their sky stays pinker behind them)
const MOON := Color(0.93, 0.9, 1.0)
const MOON_HALO := Color(0.34, 0.22, 0.42)
const MOON_LIGHT := Color(0.66, 0.7, 1.0)        # its light on the road and the craft (the level's one directional light)
## Where the moon hangs: ahead and to the left off the start line, low, so the run opens on it.
const MOON_DIR := Vector3(-0.776, 0.37, 0.511)
const MOON_COS := 0.9952

# --- the mass (the 60%): three near-black violets, and what the moon adds to a face turned to it
const MASS := Color(0.055, 0.039, 0.094)
const MASS_BLUE := Color(0.039, 0.051, 0.11)
const MASS_PLUM := Color(0.078, 0.039, 0.106)
const MASS_LIT := Color(0.13, 0.11, 0.24)

# --- the light (the 10%)
const WINDOW_CYAN := Color(0.25, 0.8, 1.0)
const WINDOW_WHITE := Color(0.72, 0.9, 1.0)
const AMBER := Color(1.0, 0.62, 0.22)            # the exception: the race's own signage, the odd window
const BEACON := Color("ff2a1a")                  # warning beacons on the tops
const LAMP := Color(0.8, 0.74, 1.0)              # violet-white: the lamps along the road

# --- the names the track's scripts were written against (2026-11-18), now in this palette
const SODIUM := LAMP                             # (was sodium orange: the crews' floodlights)
const WORK := Color(0.72, 0.9, 1.0)              # cold work lamps: now the windows' blue-white
const BOOST_PAD := Color("ff7a1f")               # boost pads: hot orange, the one warm thing on the road, so it reads at speed
const STEEL := Color(0.085, 0.085, 0.15)
const RUST := Color(0.075, 0.06, 0.125)
const GRIME := Color(0.03, 0.024, 0.05)

const TEX := "res://assets/third-party/polyhaven/"

static var _rust: StandardMaterial3D
static var _steel: StandardMaterial3D
static var _concrete: StandardMaterial3D


static func v3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


## One of these display colours as the radiance this level's tone map shows as it: for a material that works in radiance (the
## craft's painted reflections take the sky this way: CityCars.set_sky(radiance(SKY_HORIZON), radiance(SKY_MID), radiance(SKY_ZENITH))).
static func radiance(c: Color) -> Vector3:
	var r := Game.view.display_to_radiance(c)
	return Vector3(r.r, r.g, r.b)


## Give a painted shader the palette: the sky and moon, the masses, the windows, and the level's haze as it stands right now
## (call after the level has set its fog). Any of mine takes it: a uniform the shader does not have is ignored.
static func paint(m: ShaderMaterial) -> void:
	m.set_shader_parameter(&"sky_zen", v3(SKY_ZENITH))
	m.set_shader_parameter(&"sky_mid", v3(SKY_MID))
	m.set_shader_parameter(&"sky_hor", v3(SKY_HORIZON))
	m.set_shader_parameter(&"sky_low", v3(SKY_LOW))
	m.set_shader_parameter(&"moon_col", v3(MOON))
	m.set_shader_parameter(&"moon_halo", v3(MOON_HALO))
	m.set_shader_parameter(&"moon_dir", MOON_DIR.normalized())
	m.set_shader_parameter(&"moon_cos", MOON_COS)
	m.set_shader_parameter(&"mass", v3(MASS))
	m.set_shader_parameter(&"mass_a", v3(MASS))
	m.set_shader_parameter(&"mass_b", v3(MASS_BLUE))
	m.set_shader_parameter(&"mass_c", v3(MASS_PLUM))
	m.set_shader_parameter(&"mass_lit", v3(MASS_LIT))
	m.set_shader_parameter(&"win_cool", v3(WINDOW_CYAN))
	m.set_shader_parameter(&"win_pale", v3(WINDOW_WHITE))
	m.set_shader_parameter(&"win_warm", v3(AMBER))
	m.set_shader_parameter(&"beacon", v3(BEACON))
	m.set_shader_parameter(&"red", v3(BEACON))
	m.set_shader_parameter(&"white", v3(WINDOW_WHITE))
	m.set_shader_parameter(&"cyan", v3(WINDOW_CYAN))
	var view := Game.view
	m.set_shader_parameter(&"haze_col", v3(view.fog_color))
	m.set_shader_parameter(&"haze_near", view.fog_near)
	m.set_shader_parameter(&"haze_far", view.fog_far)


## A solid light of one of the palette's colours for a box or a strip (unshaded): `energy` 1 is the colour itself on screen, more burns
## into the bloom.
static func light(c: Color, energy: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var r := Game.view.display_to_radiance(Color(minf(c.r * energy, 1.0), minf(c.g * energy, 1.0), minf(c.b * energy, 1.0)))
	m.albedo_color = Color(r.r, r.g, r.b) * maxf(1.0, energy)
	return m


static func road_textures(m: ShaderMaterial) -> void:
	m.set_shader_parameter(&"plate_tex", load(TEX + "utility_ship_steel.jpg"))
	m.set_shader_parameter(&"plate_normal", load(TEX + "utility_ship_normal.jpg"))
	m.set_shader_parameter(&"plate_rough", load(TEX + "utility_ship_roughness.jpg"))
	m.set_shader_parameter(&"asphalt_tex", load(TEX + "asphalt_02.jpg"))
	m.set_shader_parameter(&"rust_tex", load(TEX + "rusty_metal_02.jpg"))
	m.set_shader_parameter(&"concrete_tex", load(TEX + "cracked_concrete_wall/textures/cracked_concrete_wall_diff_1k.jpg"))
	m.set_shader_parameter(&"concrete_normal", load(TEX + "cracked_concrete_wall/textures/cracked_concrete_wall_nor_gl_1k.jpg"))
	m.set_shader_parameter(&"sodium", Vector3(SODIUM.r, SODIUM.g, SODIUM.b))


## Structural steel, dark violet (girders, hoops, ribs, gantries, the dome's frame), triplanar so any box takes it. (Was rusted steel:
## the name stays for the scripts that ask for it.)
static func rust() -> StandardMaterial3D:
	if _rust == null:
		_rust = _tri(TEX + "utility_ship_steel.jpg", Color(0.3, 0.25, 0.48), 0.5, 0.55, 0.22)
		_rust.normal_enabled = true
		_rust.normal_texture = load(TEX + "utility_ship_normal.jpg")
		_rust.normal_scale = 0.6
	return _rust


## Dark worn plate, a step bluer and glossier (decks, armour, the concourse).
static func steel() -> StandardMaterial3D:
	if _steel == null:
		_steel = _tri(TEX + "utility_ship_steel.jpg", Color(0.32, 0.33, 0.56), 0.36, 0.65, 0.18)
		_steel.normal_enabled = true
		_steel.normal_texture = load(TEX + "utility_ship_normal.jpg")
	return _steel


## Poured concrete, cold and stained (barriers, footings).
static func concrete() -> StandardMaterial3D:
	if _concrete == null:
		_concrete = _tri(TEX + "cracked_concrete_wall/textures/cracked_concrete_wall_diff_1k.jpg", Color(0.34, 0.31, 0.46), 0.82, 0.0, 0.25)
		_concrete.normal_enabled = true
		_concrete.normal_texture = load(TEX + "cracked_concrete_wall/textures/cracked_concrete_wall_nor_gl_1k.jpg")
	return _concrete


static func _tri(path: String, tint: Color, rough: float, metal: float, scale: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(path)
	m.albedo_color = tint
	m.roughness = rough
	m.metallic = metal
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	return m
