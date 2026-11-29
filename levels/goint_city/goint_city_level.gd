class_name GointCityLevel
extends Level
## GOINT CITY (user, 2026-11-22): the city of FOINT's rival, on the endless sunlit side of the world FOINT holds the night of, and its opposite in every way. docs/goint_city.md is the plan.
## Built so far: the look slice (goint_corner.gd: the Premium Circle where the boulevard toward -z leaves it). The sun never moves; this level turns the View's sun to it and gives it back.

const SPAWN := {"x": 21.0, "y": 0.15, "z": -205.0, "yaw": 0.0}     # on the boulevard's east sidewalk, looking up it at the statue

## The look (core/looks.gd): a crisp clear noon. Bloom only for what is truly hot (a pale wall in the sun must not glow), cool shade, warm highlights, almost no vignette or grain.
var look := {"ao": 0.75, "ao_radius": 1.3, "ao_fade": 80.0, "mist": 0.0,
	"bloom": 0.22, "bloom_threshold": 0.9, "bloom_knee": 0.12, "bloom_hot": 0.55, "bloom_luma": 1.0, "bloom_spread": 0.7,
	"scurve": 0.1, "saturation": 1.04, "vibrance": 0.14, "shadow_tint": [0.95, 0.99, 1.07], "high_tint": [1.03, 1.0, 0.96], "vignette": 0.16, "vignette_tint": [0.02, 0.03, 0.06],
	"grain": 0.008, "sharpen": 0.22}

var gl: GointLook = null
var _sky: MeshInstance3D = null
var _sun_was := Transform3D.IDENTITY
var _movers: Array[Mover] = []
var _t := 0.0


## Something in the city that keeps moving (tower rings turning, gardens bobbing in the air, the blimp on its round): the level moves them each frame, a few dozen at most
class Mover:
	var node: Node3D
	var base := Transform3D.IDENTITY
	var spin := 0.0          # radians a second round its own up axis
	var bob := 0.0           # metres up and down
	var orbit := 0.0         # radians a second round the statue, at its own radius and height, facing the way it goes
	var phase := 0.0


func build() -> void:
	_render_state()
	gl = GointLook.new()
	gl.make()
	_sky_dome()
	GointCorner.new(self, gl).build()
	world.spawn = SPAWN.duplicate()
	world.target_spots = []           # no shooting-range dummies or ammo pods (Combat._build_range)
	world.pickup_spots = []
	world.clerk_spot = [0.0, -2500.0]
	world.fall_reset_y = -20.0


func add_mover(node: Node3D, spin: float, bob: float, orbit: float = 0.0) -> void:
	var m := Mover.new()
	m.node = node
	m.base = node.transform
	m.spin = spin
	m.bob = bob
	m.orbit = orbit
	m.phase = fposmod(node.position.x * 0.37 + node.position.z * 0.21, TAU)
	_movers.append(m)


func tick(dt: float) -> void:
	_t += dt
	for m in _movers:
		var xf := m.base
		if m.orbit != 0.0:
			var a := m.phase + _t * m.orbit
			var rr := Vector2(m.base.origin.x, m.base.origin.z).length()
			xf.origin = Vector3(sin(a) * rr, m.base.origin.y, cos(a) * rr)
			xf.basis = Basis(Vector3.UP, a + PI * 0.5 * signf(m.orbit))
		if m.spin != 0.0:
			xf.basis = Basis(Vector3.UP, _t * m.spin) * xf.basis
		if m.bob != 0.0:
			xf.origin.y += sin(_t * 0.45 + m.phase) * m.bob
			xf.basis = Basis(Vector3(1, 0, 0), sin(_t * 0.31 + m.phase) * 0.012) * xf.basis
		m.node.transform = xf


func on_exit() -> void:
	if Game.view != null and Game.view.sun != null:
		Game.view.sun.global_transform = _sun_was


## Once the camera is placed: the sky dome sits on it
func camera_placed(cam: Vector3, _real_dt: float) -> void:
	if _sky != null:
		_sky.global_position = cam


## the light: a high white sun, a blue sky over pale ground, aerial perspective that turns the far city pale blue
func _render_state() -> void:
	var v := Game.view
	v.apply_render_state({"background": GointLook.HORIZON, "tone_mapping": View.TONE_ACES, "exposure": 0.92, "fog": [GointLook.FOG, 0.00045],
		"hemi": [Color("b8cbe4"), Color("e8dfce"), 1.3], "sun": [Color("fff3df"), 4.6], "sun_cast": true, "sun_lean": false, "clip": [0.1, 4000.0]})
	_sun_was = v.sun.global_transform
	v.sun.look_at_from_position(GointLook.sun_dir() * 100.0, Vector3.ZERO)
	v.sun.directional_shadow_max_distance = 110.0


func _sky_dome() -> void:
	var m := SphereMesh.new()
	m.radius = 1000.0
	m.height = 2000.0
	m.radial_segments = 48
	m.rings = 24
	_sky = MeshInstance3D.new()
	_sky.name = "Sky"
	_sky.mesh = m
	_sky.material_override = gl.mats[&"sky"]
	_sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sky.extra_cull_margin = 16384.0
	add_child(_sky)
