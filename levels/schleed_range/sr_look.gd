class_name SrLook
extends RefCounted
## SCHLEEDTECH RANGE 09 palette, textures, shaders and materials, all built once at level load.
## Target look: AAA PS2-era golden-hour canyon skunkworks — terracotta rock, dark gunmetal steel,
## spiked crimson Schleed armor plate, amber-orange hard-light fields, and 90s phosphor-green CRTs.

const D := "res://levels/schleed_range/"
const TEX_DIR := "res://assets/schleed/tex/"

const SUN_AZ := 0.52       # golden-hour late afternoon sun shining from southwest across the canyon
const SUN_EL := 0.50       # ~29 degrees up so cliffs & gantries cast strong sculptural light/shade

const SKY_HORIZON := Color("e69a5c")
const FOG_COLOR := Color("cf8755")
const AMBER := Color("ff6e0c")
const AMBER_HOT := Color("ff9f38")
const CRIMSON := Color("b8241d")
const CRT_GREEN := Color("46ff82")

var mats: Dictionary = {}
var _solid_shader: Shader
var _shield_shader: Shader
var _crt_shader: Shader
var _sky_shader: Shader


static func sun_dir() -> Vector3:
	return Vector3(sin(SUN_AZ) * cos(SUN_EL), sin(SUN_EL), -cos(SUN_AZ) * cos(SUN_EL)).normalized()


func make() -> void:
	_solid_shader = load(D + "schleed_solid.gdshader")
	_shield_shader = load(D + "schleed_shield.gdshader")
	_crt_shader = load(D + "schleed_crt.gdshader")
	_sky_shader = load(D + "schleed_sky.gdshader")

	var sky := ShaderMaterial.new()
	sky.shader = _sky_shader
	sky.set_shader_parameter(&"sun_dir", sun_dir())
	sky.render_priority = -100
	mats[&"sky"] = sky

	mats[&"canyon"] = _solid("canyon_rock.png", Vector2(0.125, 0.125), 0.90, 0.0, 0.12, Color("f8d8c4"), 0.10)
	mats[&"canyon_far"] = _solid("canyon_rock.png", Vector2(0.08, 0.08), 0.92, 0.0, 0.08, Color("cf8d68"), 0.06)
	mats[&"deck"] = _solid("deck_steel.png", Vector2(0.25, 0.25), 0.52, 0.55, 0.42, Color.WHITE, 0.14)
	mats[&"wall"] = _solid("wall_schleed.png", Vector2(0.25, 0.25), 0.58, 0.35, 0.35, Color.WHITE, 0.14)
	mats[&"crimson"] = _solid("armor_crimson.png", Vector2(0.25, 0.25), 0.44, 0.45, 0.45, Color.WHITE, 0.18)
	mats[&"trim"] = _solid("trim_schleed.png", Vector2(0.25, 0.25), 0.48, 0.50, 0.40, Color.WHITE, 0.16)
	mats[&"crate"] = _solid("crate_schleed.png", Vector2(1.0, 1.0), 0.56, 0.30, 0.35, Color.WHITE, 0.14)

	var metal_dark := StandardMaterial3D.new()
	metal_dark.albedo_color = Color("232730")
	metal_dark.roughness = 0.45
	metal_dark.metallic = 0.65
	mats[&"metal_dark"] = metal_dark

	var rail_steel := StandardMaterial3D.new()
	rail_steel.albedo_color = Color("6e7685")
	rail_steel.roughness = 0.38
	rail_steel.metallic = 0.80
	mats[&"rail_steel"] = rail_steel

	var glow_amber := StandardMaterial3D.new()
	glow_amber.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_amber.albedo_color = Color(1.32, 0.52, 0.08)
	mats[&"glow_amber"] = glow_amber

	var glow_crimson := StandardMaterial3D.new()
	glow_crimson.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_crimson.albedo_color = Color(1.5, 0.22, 0.12)
	mats[&"glow_crimson"] = glow_crimson

	var glow_cyan := StandardMaterial3D.new()
	glow_cyan.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_cyan.albedo_color = Color(0.28, 1.25, 1.35)
	mats[&"glow_cyan"] = glow_cyan

	var crt := ShaderMaterial.new()
	crt.shader = _crt_shader
	crt.set_shader_parameter(&"screen_tex", ResourceLoader.load(TEX_DIR + "crt_hud.png"))
	crt.set_shader_parameter(&"glow", 1.30)
	mats[&"crt"] = crt

	for s: String in ["sign_welcome", "sign_goint", "sign_bridge", "sign_court", "sign_sector2", "sign_kiln"]:
		mats[StringName(s)] = _solid(s + ".png", Vector2(1.0, 1.0), 0.52, 0.30, 0.35, Color.WHITE, 0.10, 0.12)

	mats[&"shield_base"] = make_shield_mat()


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


func make_shield_mat(tint: Color = AMBER, opacity: float = 0.72, hex_scale: float = 2.6, speed: float = 0.65, mode: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shield_shader
	m.set_shader_parameter(&"tint", Vector3(tint.r, tint.g, tint.b))
	m.set_shader_parameter(&"opacity", opacity)
	m.set_shader_parameter(&"hex_scale", hex_scale)
	m.set_shader_parameter(&"speed", speed)
	m.set_shader_parameter(&"charge", 1.0)
	m.set_shader_parameter(&"warn", 0.0)
	m.set_shader_parameter(&"hit_flash", 0.0)
	m.set_shader_parameter(&"reveal", 1.0)
	m.set_shader_parameter(&"damage_frac", 0.0)
	m.set_shader_parameter(&"mode", mode)
	m.set_shader_parameter(&"hit_uv", Vector2(0.5, 0.5))
	return m
