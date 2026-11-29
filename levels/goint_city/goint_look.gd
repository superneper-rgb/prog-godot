class_name GointLook
extends RefCounted
## GOINT CITY's palette, light and materials, all made once at level load. The palette is FOINT CITY's turned over: 60% sunlit ivory and white (stone, render, enamel), 30% the sky's blue
## and what carries it (glass, pools, the shade), 10% GOINT blue glow and pale gold. White stays below full white so the sun's highlights have room above it; shade is cool sky blue, never grey.
## The sun never moves (the day side of a tidally locked world), so every surface is told where it is once. Display colours here are what the frame should show; the sky's are turned into
## radiance for the shaders after the tone map is set (View.display_to_radiance).

const D := "res://levels/goint_city/"

## The sun: on the side away from FOINT (FOINT lies toward +z), turned toward +x, 52 degrees up
const SUN_AZ := 1.22
const SUN_EL := 0.87
const DUSK_DIR := Vector3(0.0, 0.0, 1.0)

# the sky, as display colours
const ZENITH := Color("2f6fd2")
const HORIZON := Color("c4dcf2")
const DUSK := Color("9a86b8")         # the violet band low toward FOINT's night
const GLOW := Color("fff2d6")
const GROUND_SEEN := Color("d8d0c0")  # what a mirror sees below the horizon: the sunlit paving
const FOG := Color("c9dcef")

# the city's colours (display): ivory stone, white enamel, warm render, gold, GOINT blue
const IVORY := Color("e9e1d0")
const IVORY_B := Color("ddd6c8")
const ENAMEL := Color("f2f0ea")
const RENDER := Color("e4ddd0")
const GOLD := Color("ffcf73")
const GOINT_BLUE := Color("3d9bff")
const LAWN := Color("5fae3a")
const CONCRETE := Color("9d9a93")
# the Ratchet & Clank pass (2026-11-23) adds two accents inside the 10%: glazed teal domes (Metropolis's) and the founder's own toad orange (fins, the blimp's tail, some pods)
const TEAL := Color("2fb5aa")
const TOAD := Color("ff7d24")

var mats: Dictionary = {}         # key -> Material
var _sky_set: Array[ShaderMaterial] = []
var grain: NoiseTexture2D = null
var sky_params: Dictionary = {}


static func sun_dir() -> Vector3:
	return Vector3(sin(SUN_AZ) * cos(SUN_EL), sin(SUN_EL), -cos(SUN_AZ) * cos(SUN_EL))


static func lin(c: Color) -> Color:
	return c.srgb_to_linear()


func _rad(c: Color) -> Vector3:
	var r := Game.view.display_to_radiance(c)
	return Vector3(r.r, r.g, r.b)


## Call after the level's tone map is set
func make() -> void:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.02
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 4
	n.seed = 23
	grain = NoiseTexture2D.new()
	grain.width = 512
	grain.height = 512
	grain.seamless = true
	grain.noise = n
	grain.generate_mipmaps = true
	sky_params = {"g_sun_dir": sun_dir(), "g_dusk_dir": DUSK_DIR, "g_zenith": _rad(ZENITH), "g_horizon": _rad(HORIZON), "g_dusk": _rad(DUSK), "g_glow": _rad(GLOW) * 0.6,
		"g_ground": _rad(GROUND_SEEN)}
	var sky := _shader("goint_sky", {"dyo_lit": _rad(Color("d8e4f6"))})
	sky.render_priority = -100
	mats[&"sky"] = sky
	var ground := {"grain": grain, "stone": IVORY, "stone_b": IVORY_B, "gold": GOLD, "concrete": CONCRETE, "guide": GOINT_BLUE, "grass": LAWN}
	mats[&"plaza"] = _shader("goint_ground", ground.merged({"kind": 0}))
	mats[&"walk"] = _shader("goint_ground", ground.merged({"kind": 1, "axis": 1}))
	mats[&"road"] = _shader("goint_ground", ground.merged({"kind": 2, "lanes": 3.0, "lane_w": 4.0}))
	mats[&"ring_road"] = _shader("goint_ground", ground.merged({"kind": 2, "lanes": 6.0, "lane_w": 4.0}))
	mats[&"lawn"] = _shader("goint_ground", ground.merged({"kind": 3, "stripe_dir": Vector2(0.0, 1.0)}))
	var solid := {"grain": grain}
	mats[&"stone"] = _shader("goint_solid", solid.merged({"base": IVORY, "rough": 0.42, "grain_amt": 0.05, "shine": 0.8}))
	mats[&"enamel"] = _shader("goint_solid", solid.merged({"base": ENAMEL, "rough": 0.2, "f0": 0.05, "grain_amt": 0.02}))
	mats[&"render"] = _shader("goint_solid", solid.merged({"base": RENDER, "rough": 0.6, "grain_amt": 0.06, "shine": 0.5}))
	mats[&"gold"] = _shader("goint_solid", solid.merged({"base": GOLD, "rough": 0.28, "metal": 1.0, "brushed": 1.0, "grain_amt": 0.03}))
	mats[&"roof"] = _shader("goint_solid", solid.merged({"base": Color("d2cfc7"), "rough": 0.7, "joints": 1.0, "panel": Vector2(2.0, 2.0), "shine": 0.4}))
	mats[&"leaf"] = _shader("goint_leaf", {"grain": grain})
	mats[&"hedge"] = mats[&"leaf"]
	mats[&"water"] = _shader("goint_water", {"grain": grain, "tile_b": Color("6cbcf0")})
	mats[&"proxy"] = StandardMaterial3D.new()
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color.BLACK
	glow.emission_enabled = true
	glow.emission = GOINT_BLUE
	glow.emission_energy_multiplier = 2.5
	mats[&"glow"] = glow
	var shield := _shader("goint_shield", {"color": GOINT_BLUE})
	shield.render_priority = 2
	mats[&"shield"] = shield
	mats[&"far"] = _shader("goint_far", {"grain": grain, "enamel": ENAMEL, "gold": GOLD, "band_h": 1.7})
	mats[&"far_hq"] = _shader("goint_far", {"grain": grain, "enamel": ENAMEL, "gold": GOLD, "band_h": 2.5, "base_y": 0.0})
	mats[&"hill"] = _shader("goint_solid", solid.merged({"base": Color("8fa77a"), "rough": 0.95, "grain_amt": 0.2, "shine": 0.0}))
	var jet := _shader("goint_jet", {"grain": grain})
	jet.render_priority = 1
	mats[&"jet"] = jet
	mats[&"silk"] = _shader("goint_silk", {"grain": grain, "silk": Color("f4ecdc"), "gold": GOLD, "hem_y": GointCorner.Y_WALK + GointStatue.PLINTH_TOP + 3.2})
	# the towers (goint_towers.gd): white walls punched with rows of window slots, glazed domes, orange fins, steel masts and hoses, mirror balls, beacons
	var win := {"windows": 1.0, "win_glass": Color("1d3550")}
	mats[&"tower"] = _shader("goint_solid", solid.merged({"base": ENAMEL, "rough": 0.22, "f0": 0.05, "grain_amt": 0.02, "win_step": Vector2(2.2, 3.6), "win_size": Vector2(1.0, 1.75),
		"win_round": 0.35, "win_lit_amt": 0.38}).merged(win))
	mats[&"tower_b"] = _shader("goint_solid", solid.merged({"base": IVORY, "rough": 0.38, "grain_amt": 0.04, "shine": 0.7, "win_step": Vector2(3.4, 3.4), "win_size": Vector2(2.4, 1.15),
		"win_round": 0.5, "win_lit_amt": 0.5}).merged(win))
	mats[&"teal"] = _shader("goint_solid", solid.merged({"base": TEAL, "rough": 0.14, "f0": 0.06, "grain_amt": 0.04, "joints": 1.0, "panel": Vector2(1.1, 0.8)}))
	mats[&"orange"] = _shader("goint_solid", solid.merged({"base": TOAD, "rough": 0.24, "f0": 0.05, "grain_amt": 0.02}))
	mats[&"steel"] = _shader("goint_solid", solid.merged({"base": Color("b4bac2"), "rough": 0.32, "metal": 1.0, "brushed": 1.0, "grain_amt": 0.03}))
	mats[&"screen"] = _shader("goint_solid", solid.merged({"base": Color("0c141c"), "rough": 0.08, "f0": 0.06, "grain_amt": 0.0}))
	mats[&"disco"] = _shader("goint_disco", {"rows": 22.0})
	mats[&"disco_big"] = _shader("goint_disco", {"rows": 26.0, "spin": 0.05})
	mats[&"beacon"] = _shader("goint_beacon", {})
	var car := {"paint_a": Color("f1efe8"), "paint_b": GOINT_BLUE, "paint_c": TOAD, "paint_d": GOLD, "trim": GOLD, "glow": GOINT_BLUE}
	var car_parts: Array[StringName] = [&"car_paint", &"car_trim", &"car_glass", &"car_glow"]
	for i in car_parts.size():
		mats[car_parts[i]] = _shader("goint_car", car.merged({"part": i}))
	var glass := {"grain": grain, "room": Vector2(4.5, GointArch.H_FLOOR), "sill": GointArch.BAND + GointArch.SILL - 0.2, "accent": GOINT_BLUE}
	mats[&"glass"] = _shader("goint_glass", glass)
	mats[&"glass_low"] = _shader("goint_glass", glass.merged({"shop": 1.0, "room": Vector2(7.0, 6.0), "sill": 0.5, "inside": 0.45, "accent": Color("e8e2d4")}))
	mats[&"shop_glass"] = _shader("goint_glass", glass.merged({"shop": 1.0, "room": Vector2(9.0, 6.0), "sill": 0.5, "inside": 0.6, "mullion": 3.0}))


func _shader(file: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(D + file + ".gdshader")
	for k: String in sky_params:
		m.set_shader_parameter(k, sky_params[k])
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	_sky_set.append(m)
	return m
