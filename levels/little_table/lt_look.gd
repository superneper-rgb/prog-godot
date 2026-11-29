class_name LtLook
extends RefCounted
## THE LITTLE TABLE — THE VIOLET SHALLOWS palette, textures, shaders and materials.
## Target look: painterly PS2 twilight archipelago — lilac temple slate, cobalt kintsugi porcelain,
## plum terracotta roofs, carved seafoam jade, royal plum velvet, and bioluminescent turquoise shallows.

const D := "res://levels/little_table/"
const TEX_DIR := "res://assets/little_table/tex/"

const SUN_AZ := 0.48
const SUN_EL := 0.36

const SKY_HORIZON := Color("eb8f75")
const FOG_COLOR := Color("8d6386")
const GOLD := Color("f5be48")
const EMERALD := Color("2bf59c")
const VIOLET_TITAN := Color("a85cff")
const PORCELAIN_TINT := Color("f7f2e8")

var mats: Dictionary = {}
var _solid_shader: Shader
var _spectral_shader: Shader
var _water_shader: Shader
var _sky_shader: Shader


static func sun_dir() -> Vector3:
	return Vector3(sin(SUN_AZ) * cos(SUN_EL), sin(SUN_EL), -cos(SUN_AZ) * cos(SUN_EL)).normalized()


func make() -> void:
	_solid_shader = load(D + "lt_solid.gdshader")
	_spectral_shader = load(D + "lt_spectral.gdshader")
	_water_shader = load(D + "lt_water.gdshader")
	_sky_shader = load(D + "lt_sky.gdshader")

	var sky := ShaderMaterial.new()
	sky.shader = _sky_shader
	sky.set_shader_parameter(&"sun_dir", sun_dir())
	sky.render_priority = -100
	mats[&"sky"] = sky

	mats[&"slate"] = _solid("slate_lilac.png", Vector2(0.25, 0.25), 0.72, 0.0, 0.25, Color.WHITE, 0.14)
	mats[&"porcelain"] = _solid("porcelain_cobalt.png", Vector2(0.25, 0.25), 0.26, 0.08, 0.65, Color.WHITE, 0.22)
	mats[&"roof"] = _solid("terracotta_roof.png", Vector2(0.25, 0.25), 0.66, 0.05, 0.30, Color.WHITE, 0.18)
	mats[&"jade"] = _solid("jade_table.png", Vector2(0.25, 0.25), 0.34, 0.12, 0.52, Color.WHITE, 0.20)
	mats[&"timber"] = _solid("timber_lacquer.png", Vector2(0.25, 0.25), 0.50, 0.10, 0.38, Color.WHITE, 0.14)
	mats[&"velvet"] = _solid("velvet_plum.png", Vector2(0.5, 0.5), 0.88, 0.0, 0.18, Color.WHITE, 0.28)
	mats[&"basalt"] = _solid("basalt_cracked.png", Vector2(0.25, 0.25), 0.62, 0.15, 0.35, Color.WHITE, 0.35, 0.18)
	mats[&"lantern"] = _solid("paper_lantern.png", Vector2(0.5, 0.5), 0.75, 0.0, 0.10, Color.WHITE, 0.10, 0.92)

	# Unit-UV variants for 1:20 miniature props and furniture
	mats[&"slate_unit"] = _solid("slate_lilac.png", Vector2(1.0, 1.0), 0.70, 0.0, 0.28, Color.WHITE, 0.16)
	mats[&"porcelain_unit"] = _solid("porcelain_cobalt.png", Vector2(1.0, 1.0), 0.26, 0.08, 0.65, Color.WHITE, 0.22)
	mats[&"roof_unit"] = _solid("terracotta_roof.png", Vector2(1.0, 1.0), 0.66, 0.05, 0.30, Color.WHITE, 0.18)
	mats[&"jade_unit"] = _solid("jade_table.png", Vector2(0.18, 0.18), 0.32, 0.14, 0.54, Color.WHITE, 0.22)
	mats[&"velvet_unit"] = _solid("velvet_plum.png", Vector2(1.0, 1.0), 0.88, 0.0, 0.18, Color.WHITE, 0.30)

	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("e2b144")
	brass.metallic = 0.85
	brass.roughness = 0.28
	mats[&"brass"] = brass

	var glow_gold := StandardMaterial3D.new()
	glow_gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_gold.albedo_color = Color(1.42, 1.08, 0.38)
	mats[&"glow_gold"] = glow_gold

	var glow_emerald := StandardMaterial3D.new()
	glow_emerald.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_emerald.albedo_color = Color(0.28, 1.38, 0.78)
	mats[&"glow_emerald"] = glow_emerald

	var glow_violet := StandardMaterial3D.new()
	glow_violet.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_violet.albedo_color = Color(0.95, 0.45, 1.45)
	mats[&"glow_violet"] = glow_violet

	var tea_mat := StandardMaterial3D.new()
	tea_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tea_mat.albedo_color = Color(0.98, 0.72, 0.28)
	mats[&"tea"] = tea_mat

	var water := ShaderMaterial.new()
	water.shader = _water_shader
	water.render_priority = 5
	mats[&"water"] = water

	var mini_water := ShaderMaterial.new()
	mini_water.shader = _water_shader
	mini_water.set_shader_parameter(&"opacity", 0.90)
	mats[&"mini_water"] = mini_water

	mats[&"sky_hand"] = make_spectral_mat(0.0, EMERALD, 0.58)
	mats[&"titan"] = make_spectral_mat(1.0, VIOLET_TITAN, 0.68)


func _solid(tex_name: String, uv_scale: Vector2, rough: float, metal: float, spec: float, tint: Color, rim_amt: float, emissive_gain: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _solid_shader
	m.set_shader_parameter(&"albedo_tex", ResourceLoader.load(TEX_DIR + tex_name))
	m.set_shader_parameter(&"uv_scale", uv_scale)
	m.set_shader_parameter(&"rough", rough)
	m.set_shader_parameter(&"metal", metal)
	m.set_shader_parameter(&"spec", spec)
	m.set_shader_parameter(&"tint", tint)
	m.set_shader_parameter(&"rim_amt", rim_amt)
	m.set_shader_parameter(&"emissive_gain", emissive_gain)
	return m


func make_spectral_mat(mode: float = 0.0, tint: Color = EMERALD, opacity: float = 0.62) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _spectral_shader
	m.set_shader_parameter(&"mode", mode)
	m.set_shader_parameter(&"tint", Vector3(tint.r, tint.g, tint.b))
	m.set_shader_parameter(&"opacity", opacity)
	m.set_shader_parameter(&"pulse", 0.0)
	return m
