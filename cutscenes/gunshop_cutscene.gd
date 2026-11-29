class_name GunshopCutscene
extends Cutscene
## Gunshop lesson cutscene: stages the hanging CRT TV video (assets/video/gunshop.mp4) live in the hub gunshop with Tommy and the Pale Punk clerk, synced 1:1 to res://assets/video/gunshop.wav.
## Storyboard:
##   0:00  - 0:15.1  Shot 1: Wide side two-shot across the counter (clerk left, Tommy right). Unloaded SMG; Tommy grabs the stick mag (2.15s), slaps it home on the audible CLICK (~6.90s), then aims straight at the clerk's face (~12.45s).
##   0:15.1 - 0:35.65 Shot 2: Dead-center slow creeping push-in on the clerk's unblinking face as the shop lights dim, his brows furrow, mouth talks, and eyes turn bloodshot.
##   0:35.65 - 0:44.55 Shot 3: Dead-center slow push-in on Tommy's hyperrealistic exaggerated cartoon "gross-up" stare (wrinkles, eye bags, sweat, stubble, bloodshot bulging eyes + 3D normal map) with the SMG muzzle framed beside his face while the clerk screams off-screen.
##   0:44.55 - 0:47.65 Shot 4: Shaking close-up on the clerk screaming "KILL ME!!" with furious brows, wide screaming mouth, and glossy crimson blood tears pouring down both cheeks.
##   0:47.65 - 0:50.60 Shot 5: Rapid aggressive zoom straight into Tommy's hyperrealistic bloodshot eyes as the clerk shrieks.
##   0:50.60 - 0:51.80 Shot 6: Hard cut to solid black + gunshot (~51.05s). Under black: clerk slumps dead across the counter, blood bursts on the back wall & drips down the counter front, Tommy's SMG begins smoking, lights snap back to bright fluorescent.
##   0:51.80 - 0:56.95 Shot 7: Snap back to the exact Shot 1 side two-shot framing & Tommy's goofy simple cartoon face. Clerk dead on the counter, blood burst on the wall & dripping off the counter edge, smoking SMG. Tommy deadpans: "Okay. ...Now what?"
## Triggers automatically the first time Tommy walks up to the gunshop counter (story flag "gunshopLesson"), or anytime via dev console `cutscene play gunshop`. X skips.

const AUDIO_PATH := "res://assets/video/gunshop.wav"
const GROSSUP_PATH := "res://assets/cutscenes/gunshop/tommy_grossup.jpg"

# Gunshop geometry (assets/levels/hub/colliders.json):
# Interior x 8.0..21.0, z 4.5..17.5, y 0.0..4.2; counter x 16.35..17.65, z 6.0..15.0, top y = 1.05.
const CLERK_HOME := Vector3(18.9, 0.025, 10.5)
const CLERK_AT := Vector3(17.98, 0.025, 10.5)
const CLERK_DEAD_AT := Vector3(17.62, 0.36, 10.5)
const TOMMY_AT := Vector3(15.62, 0.0, 10.5)
const TOMMY_CU_AT := Vector3(14.35, 0.0, 10.5) # reverse-shot cheat position during Shots 3 & 5 so camera stays clear of counter (x=16.35)
const RESUME_AT := Vector3(14.5, 0.0, 10.5)

# Wide side two-shot from the customer side (x = 15.95 < 16.35, clear of counter slab):
# Clerk clearly on screen left, Tommy foregrounded on screen right, east back wall blood burst inside left third of frame.
const WIDE_POS := Vector3(15.95, 1.44, 7.25)
const WIDE_LOOK := Vector3(17.15, 1.18, 10.50)
const WIDE_FOV := 52.0

# Storyboard cut timestamps (seconds, verified frame-by-frame against gunshop.mp4 / gunshop.wav)
const T_SHOT2 := 15.10
const T_SHOT3 := 35.65
const T_SHOT4 := 44.55
const T_SHOT5 := 47.65
const T_BLACK := 50.60
const T_BANG := 51.05
const T_SHOT7 := 51.80
const T_FADE_OUT := 55.85
const T_RESTORE := 56.95
const T_END := 57.55

# Speech envelopes [start, end] synced to gunshop.wav
const CLERK_TALK: Array = [
	[0.45, 3.45],
	[4.25, 6.25],
	[7.90, 8.65],
	[9.95, 12.75],
	[15.40, 19.15],
	[20.00, 35.55],
	[36.00, 44.45],
	[44.55, 47.65],
	[47.65, 50.60],
]
const TOMMY_TALK: Array = [
	[3.55, 4.20],
	[7.05, 7.60],
	[9.00, 9.65],
	[13.00, 13.55],
	[52.10, 52.95],
	[53.75, 55.10],
]

const VIG_SHADER := """
shader_type canvas_item;
uniform float strength = 0.0;
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.48)) * vec2(1.45, 1.0);
	float d = length(p);
	float v = smoothstep(0.28, 0.92, d);
	COLOR = vec4(0.03, 0.0, 0.0, v * strength);
}
"""

var clerk: PalePunk = null
var shop_tv: CrtTv = null
var on_end := Callable()      # func(finished: bool, from_console: bool)
var t := 0.0

var _from_console := false
var _shot_fired := false
var _restored := false
var _skipping := false
var _prev_actor_vis := true
var _prev_flail_vis := false
var _prev_armed := false
var _prev_idx := -1
var _prev_near := 0.4
var _prev_far := 2600.0
var _smg_idx := -1
var _intro_pos := Vector3.ZERO
var _intro_look := Vector3.ZERO
var _intro_fov := 60.0

var _audio: AudioStreamPlayer = null
var _overlay_layer: CanvasLayer = null
var _vig_rect: ColorRect = null
var _vig_mat: ShaderMaterial = null
var _fade_rect: ColorRect = null

# Private Tommy puppet + cartoon talking textures + hyperrealistic gross-up texture
var _t_an: Animator = null
var _t_p: Player = null
var _t_mats: Array[StandardMaterial3D] = []
var _t_tex: Dictionary = {}
var _t_gross_tint := Color.WHITE
var _t_key := ""

# Cutscene props (wall blood burst, counter pool, counter front drips, muzzle smoke, horror lights)
var _props: Node3D = null
var _wall_blood: MeshInstance3D = null
var _counter_blood: MeshInstance3D = null
var _front_drip: MeshInstance3D = null
var _red_light: OmniLight3D = null
var _key_light: OmniLight3D = null
var _shop_lights: Array = []      # [[Light3D, orig_energy]]
var _smoke_puffs: Array[Dictionary] = []
var _smoke_on := false


func _ready() -> void:
	Game.cutscenes[&"gunshop_cutscene"] = self
	_audio = AudioStreamPlayer.new()
	_audio.name = "GunshopAudio"
	_audio.bus = &"SFX"
	_audio.volume_db = -4.5
	add_child(_audio)


func _exit_tree() -> void:
	if on:
		_audio.stop()
		_restore_world()
		on = false
	Game.cutscenes.erase(&"gunshop_cutscene")
	_clear_overlay()


func _process(_delta: float) -> void:
	if _audio != null and on:
		_audio.stream_paused = Game.paused


## True when the player walks up to the gunshop counter inside the store.
func zone(p: Player) -> bool:
	return absf(p.y) < 1.2 and p.x > 13.0 and p.x < 16.5 and p.z > 7.5 and p.z < 13.5


# ---- Tommy puppet + face kit (cartoon talking faces + hyperrealistic gross-up close-up face) ----

static func _puppet() -> Player:
	var p := Player.new(null)
	p.world = Game.world
	p.x = TOMMY_AT.x
	p.y = TOMMY_AT.y
	p.z = TOMMY_AT.z
	p.yaw = PI / 2.0
	p.grounded = true
	p.flip = -1.0
	p.mode = &"normal"
	p.hp = 100.0
	p.max_hp = 100.0
	return p


static func _px(g: Image, x: float, y: float, w: float, h: float, col: Color) -> void:
	g.fill_rect(Rect2i(roundi(x / 4.0) * 4, roundi(y / 4.0) * 4, maxi(4, roundi(w / 4.0) * 4), maxi(4, roundi(h / 4.0) * 4)), col)


## Simple cartoon bean mouths (0 shut, 1-2 talking) on 512x512 tm_body for Shots 1 & 7.
static func _paint_cartoon_face(g: Image, mouth: int) -> void:
	var CREAM := Color("#ede6d6")
	var INK := Color("#1a1618")
	var INSIDE := Color("#4a0e10")
	_px(g, 168, 328, 176, 84, CREAM)
	if mouth == 0:
		_px(g, 200, 372, 112, 8, INK)
		_px(g, 188, 364, 12, 8, INK)
		_px(g, 312, 364, 12, 8, INK)
	else:
		var w := 64.0 + mouth * 26.0
		var h := 10.0 + mouth * 18.0
		var x := 256.0 - w / 2.0
		var y := 360.0
		_px(g, x - 4.0, y - 4.0, w + 8.0, h + 8.0, INK)
		_px(g, x, y, w, h, INSIDE)
		if mouth >= 2:
			_px(g, x + 8.0, y, w - 16.0, 8.0, Color("#f4efe2"))


## Composites the painted hyperrealistic cartoon gross-up artwork (loaded directly from raw JPEG bytes, no .import needed)
## onto a full-res 1024x1024 tm_body UV map via native C++ blit_rect (< 2 ms, zero stutter) with exact eye/mouth alignment
## and GPU cream color matching so it wraps seamlessly onto Tommy's 3D bean head.
func _build_grossup_tex(base512: Image) -> void:
	var bytes := FileAccess.get_file_as_bytes(GROSSUP_PATH)
	var src := Image.new()
	var loaded := false
	if not bytes.is_empty():
		loaded = (src.load_jpg_from_buffer(bytes) == OK) or (src.load_png_from_buffer(bytes) == OK) or (src.load_webp_from_buffer(bytes) == OK)
	if not loaded or src.get_width() < 16 or src.get_height() < 16:
		push_warning("gunshop_cutscene: could not load gross-up texture " + GROSSUP_PATH)
		var fb := base512.duplicate() as Image
		fb.generate_mipmaps()
		_t_tex["grossup"] = ImageTexture.create_from_image(fb)
		return
	if src.is_compressed():
		src.decompress()
	src.convert(Image.FORMAT_RGBA8)
	src.clear_mipmaps()
	# Align generated eyes (27.5%/72.5%, 36.0%) & mouth (75.5%) onto Tommy's tm_body eyes (32.4%/67.6%, 38.3%) & mouth (72.7%)
	var sw := 820
	var sh := 880
	var ox := 102
	var oy := 75
	src.resize(sw, sh, Image.INTERPOLATE_BILINEAR)

	# Sample painting outer cream vs Tommy's stock tm_body cream so the entire bean body matches seamlessly with zero border
	var bg_src := (src.get_pixel(8, 8) + src.get_pixel(sw - 9, 8) + src.get_pixel(8, sh - 9) + src.get_pixel(sw - 9, sh - 9)) * 0.25
	var bg_dst := base512.get_pixel(22, 256)
	_t_gross_tint = Color(
		clampf(bg_dst.r / maxf(0.1, bg_src.r), 0.75, 1.25),
		clampf(bg_dst.g / maxf(0.1, bg_src.g), 0.75, 1.25),
		clampf(bg_dst.b / maxf(0.1, bg_src.b), 0.75, 1.25),
		1.0)

	var out := Image.create(1024, 1024, false, Image.FORMAT_RGBA8)
	out.fill(Color(bg_src.r, bg_src.g, bg_src.b, 1.0))
	out.blit_rect(src, Rect2i(0, 0, sw, sh), Vector2i(ox, oy))
	out.generate_mipmaps()
	_t_tex["grossup"] = ImageTexture.create_from_image(out)


func _face_kit(an: Animator) -> void:
	_t_mats.clear()
	var orig: Texture2D = null
	for mi: Node in an.actor.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for s in m.mesh.get_surface_count():
			var mesh_mat := m.mesh.surface_get_material(s)
			if mesh_mat == null or mesh_mat.resource_name != "tm_body":
				continue
			var ov := m.get_surface_override_material(s)
			var src: Material = ov if ov is StandardMaterial3D else mesh_mat
			if src is StandardMaterial3D and (src as StandardMaterial3D).albedo_texture != null:
				var d := (src as StandardMaterial3D).duplicate() as StandardMaterial3D
				m.set_surface_override_material(s, d)
				_t_mats.append(d)
				orig = d.albedo_texture
	if orig == null:
		return
	var base := orig.get_image()
	if base == null:
		return
	if base.is_compressed():
		base.decompress()
	base.convert(Image.FORMAT_RGBA8)
	base.clear_mipmaps()
	base.resize(512, 512, Image.INTERPOLATE_BILINEAR)
	for mouth in 3:
		var img := base.duplicate() as Image
		_paint_cartoon_face(img, mouth)
		img.generate_mipmaps()
		_t_tex["cartoon_%d" % mouth] = ImageTexture.create_from_image(img)
	_build_grossup_tex(base)


func _set_face(k: String) -> void:
	if k == _t_key or not _t_tex.has(k):
		return
	_t_key = k
	var is_gross := k == "grossup"
	for m: StandardMaterial3D in _t_mats:
		m.albedo_texture = _t_tex[k]
		m.albedo_color = _t_gross_tint if is_gross else Color.WHITE


func _build_tommy() -> void:
	var B := Builds.character_build("tommy")
	var an := Animator.new((load(B.file) as PackedScene).instantiate(), B)
	add_child(an.actor)
	_t_an = an
	_t_p = _puppet()
	_face_kit(an)
	an.pose_hook = _tommy_pose


func _tommy_pose(a: Animator) -> void:
	# Shots 3-5: freeze Tommy's head/torso dead-straight into the camera (kills idle gaze drift & aim torso twist!)
	if t >= T_SHOT3 and t < T_BLACK:
		a.pose[Animator.PELVIS] = Vector3.ZERO
		a.pose[Animator.SPINE1] = Vector3(0.02, 0.0, 0.0)
		a.pose[Animator.SPINE2] = Vector3.ZERO
		a.pose[Animator.CHEST] = Vector3.ZERO
		a.pose[Animator.NECK] = Vector3.ZERO
		a.pose[Animator.HEAD] = Vector3(-0.04, 0.0, 0.0)
		a.prop_v = 0.35
		return

	# Shots 1 & 7: calm stance (damp out random idle head wandering), subtle deadpan nods on Tommy's replies
	var hv := a.pose[Animator.HEAD]
	hv.y *= 0.12
	a.pose[Animator.HEAD] = hv
	var nv := a.pose[Animator.NECK]
	nv.y *= 0.12
	a.pose[Animator.NECK] = nv
	var nod := 0.0
	if t >= 3.55 and t <= 4.25:
		nod = 0.09 * sin(seg(t, 3.55, 4.25) * PI)
	elif t >= 7.00 and t <= 7.65:
		nod = 0.09 * sin(seg(t, 7.00, 7.65) * PI)
	elif t >= 8.95 and t <= 9.65:
		nod = 0.08 * sin(seg(t, 8.95, 9.65) * PI)
	elif t >= 13.00 and t <= 13.60:
		nod = 0.08 * sin(seg(t, 13.00, 13.60) * PI)
	elif t >= 52.10 and t <= 55.20:
		nod = 0.045 * sin((t - 52.10) * 4.5)
	var look_up := -0.07 if (t >= 12.45 and t < T_BLACK) else (-0.02 if t >= T_SHOT7 else -0.04)
	add_pose(a, &"head", look_up + nod, 0.0, 0.0)


func _tommy_eyes() -> Vector3:
	if _t_an != null and _t_an.by_key.has(&"head"):
		return _t_an.bone_world_pos(_t_an.by_key[&"head"].bone) + Vector3(0.0, 0.085, 0.0)
	return TOMMY_AT + Vector3(0.0, 1.08, 0.0)


func _set_mag_visible(vis: bool) -> void:
	if _t_an != null and _t_an.wv != null and _t_an.wv.info != null and _t_an.wv.info.mag != null:
		_t_an.wv.info.mag.obj.visible = vis


# ---- Procedural blood splatter (wall burst, counter pool, counter front drips), muzzle smoke, and horror lighting ----

static func _make_splatter_tex(kind: String) -> ImageTexture:
	var sz := 256
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 90421 if kind == "wall" else (41877 if kind == "pool" else 77319)
	if kind == "drip":
		# Vertical crimson blood rivulets running straight down the front face of the counter
		for i in 12:
			var dx := sz * 0.5 + rng.randf_range(-58.0, 58.0)
			var y0 := rng.randf_range(0.0, 18.0)
			var dl := rng.randf_range(75.0, 215.0)
			var w0 := rng.randf_range(4.5, 11.0)
			var steps := 36
			for s in steps:
				var u := float(s) / float(steps - 1)
				var px := dx + sin(u * 5.0 + i) * 2.2
				var py := y0 + dl * u
				var r := maxf(2.0, w0 * (1.0 - u * 0.52))
				if s == steps - 1:
					r *= 1.45
				_disc(img, px, py, r, Color(0.46, 0.014, 0.018, 0.94))
		# Thick blood rim right along the top counter edge
		for i in 18:
			var bx := sz * 0.5 + rng.randf_range(-64.0, 64.0)
			var by := rng.randf_range(2.0, 22.0)
			_disc(img, bx, by, rng.randf_range(8.0, 22.0), Color(0.36, 0.01, 0.014, 0.96))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)

	var pool := kind == "pool"
	var cx := sz * 0.5
	var cy := sz * (0.5 if pool else 0.44)
	var blobs := 28 if pool else 46
	for i in blobs:
		var ang := rng.randf() * TAU
		var dist := pow(rng.randf(), 1.55) * (sz * (0.30 if pool else 0.35))
		var bx := cx + cos(ang) * dist
		var by := cy + sin(ang) * dist * (0.85 if pool else 0.92)
		var r := rng.randf_range(12.0, 44.0) if i < 9 else rng.randf_range(3.5, 19.0)
		var dark := rng.randf() < 0.35
		var col := Color(0.30, 0.01, 0.015, 0.96) if dark else Color(0.62, 0.025, 0.03, 0.94)
		_disc(img, bx, by, r, col)
	if not pool:
		for i in 24:
			var ang := rng.randf() * TAU
			var d0 := rng.randf_range(16.0, 38.0)
			var d1 := d0 + rng.randf_range(26.0, 78.0)
			var r0 := rng.randf_range(3.2, 8.0)
			var steps := 14
			for s in steps:
				var u := float(s) / float(steps - 1)
				var px := cx + cos(ang) * lerpf(d0, d1, u)
				var py := cy + sin(ang) * lerpf(d0, d1, u)
				_disc(img, px, py, maxf(1.4, r0 * (1.0 - u * 0.72)), Color(0.55, 0.018, 0.024, 0.92 - u * 0.25))
		for i in 10:
			var dx := cx + rng.randf_range(-58.0, 58.0)
			var y0 := cy + rng.randf_range(-10.0, 26.0)
			var dl := rng.randf_range(40.0, 102.0)
			var w := rng.randf_range(2.5, 5.2)
			var steps := 24
			for s in steps:
				var u := float(s) / float(steps - 1)
				_disc(img, dx + sin(u * 6.0 + i) * 1.5, y0 + dl * u, w * (1.0 - u * 0.38), Color(0.45, 0.014, 0.018, 0.92))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _disc(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var x0 := maxi(0, int(floor(cx - r)))
	var x1 := mini(w - 1, int(ceil(cx + r)))
	var y0 := maxi(0, int(floor(cy - r)))
	var y1 := mini(h - 1, int(ceil(cy + r)))
	var r2 := r * r
	for y in range(y0, y1 + 1):
		var dy := float(y) - cy
		for x in range(x0, x1 + 1):
			var dx := float(x) - cx
			var d2 := dx * dx + dy * dy
			if d2 <= r2:
				var edge := clampf((1.0 - sqrt(d2) / maxf(0.001, r)) * 2.8, 0.0, 1.0)
				var dst := img.get_pixel(x, y)
				var a := col.a * edge
				var out_a := a + dst.a * (1.0 - a)
				if out_a > 0.001:
					var rgb := Color(
						(col.r * a + dst.r * dst.a * (1.0 - a)) / out_a,
						(col.g * a + dst.g * dst.a * (1.0 - a)) / out_a,
						(col.b * a + dst.b * dst.a * (1.0 - a)) / out_a,
						out_a)
					img.set_pixel(x, y, rgb)


static func _make_smoke_tex() -> ImageTexture:
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := float(sz) * 0.5
	for y in sz:
		for x in sz:
			var d := Vector2(float(x) - c, float(y) - c).length() / c
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 2.1)
			img.set_pixel(x, y, Color(0.84, 0.85, 0.87, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _build_props() -> void:
	_props = Node3D.new()
	_props.name = "GunshopCutsceneProps"
	add_child(_props)

	# East back wall blood burst — placed cleanly inside the left third of Shot 7's frustum (x=20.88, z=11.15)
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_texture = _make_splatter_tex("wall")
	wall_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wall_mat.roughness = 0.20
	wall_mat.metallic = 0.04
	wall_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var wall_q := QuadMesh.new()
	wall_q.size = Vector2(2.25, 1.90)
	_wall_blood = MeshInstance3D.new()
	_wall_blood.mesh = wall_q
	_wall_blood.material_override = wall_mat
	_wall_blood.position = Vector3(20.88, 1.62, 11.15)
	_wall_blood.rotation = Vector3(0.0, -PI / 2.0, 0.0)
	_wall_blood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wall_blood.visible = false
	_props.add_child(_wall_blood)

	# Glossy crimson pool on top of the counter under the clerk's slumped head (counter top y = 1.05)
	var pool_mat := StandardMaterial3D.new()
	pool_mat.albedo_texture = _make_splatter_tex("pool")
	pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pool_mat.roughness = 0.14
	pool_mat.metallic = 0.06
	pool_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pool_q := QuadMesh.new()
	pool_q.size = Vector2(1.40, 1.25)
	_counter_blood = MeshInstance3D.new()
	_counter_blood.mesh = pool_q
	_counter_blood.material_override = pool_mat
	_counter_blood.position = Vector3(16.82, 1.098, 10.48)
	_counter_blood.rotation = Vector3(-PI / 2.0, 0.0, 0.0)
	_counter_blood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_counter_blood.visible = false
	_props.add_child(_counter_blood)

	# Crimson blood drips running straight down the customer-facing front face of the counter (x = 16.35)
	var drip_mat := StandardMaterial3D.new()
	drip_mat.albedo_texture = _make_splatter_tex("drip")
	drip_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drip_mat.roughness = 0.14
	drip_mat.metallic = 0.06
	drip_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var drip_q := QuadMesh.new()
	drip_q.size = Vector2(1.10, 0.80)
	_front_drip = MeshInstance3D.new()
	_front_drip.mesh = drip_q
	_front_drip.material_override = drip_mat
	_front_drip.position = Vector3(16.28, 0.68, 10.48)
	_front_drip.rotation = Vector3(0.0, -PI / 2.0, 0.0)
	_front_drip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_front_drip.visible = false
	_props.add_child(_front_drip)

	# Dramatic horror lighting during Shots 2-5 (real Godot energy calibrated against the hub's bright shop lights)
	_red_light = OmniLight3D.new()
	_red_light.position = Vector3(16.90, 2.05, 10.0)
	_red_light.light_color = Color(1.0, 0.12, 0.08)
	_red_light.light_energy = 0.0
	_red_light.omni_range = 8.5
	_red_light.shadow_enabled = false
	_props.add_child(_red_light)

	# Harsh side-raking key light so Tommy's gross-up normal map wrinkles, eye bags, and stubble pop dramatically
	_key_light = OmniLight3D.new()
	_key_light.position = Vector3(16.35, 1.65, 9.75)
	_key_light.light_color = Color(0.95, 0.92, 0.88)
	_key_light.light_energy = 0.0
	_key_light.omni_range = 6.0
	_key_light.shadow_enabled = false
	_props.add_child(_key_light)

	# Muzzle smoke wisps curling lazily off the SMG in Shot 7
	var smoke_tex := _make_smoke_tex()
	var smoke_q := QuadMesh.new()
	smoke_q.size = Vector2(0.18, 0.18)
	_smoke_puffs.clear()
	for i in 7:
		var sm := StandardMaterial3D.new()
		sm.albedo_texture = smoke_tex
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		sm.albedo_color = Color(0.86, 0.88, 0.90, 0.0)
		var mi := MeshInstance3D.new()
		mi.mesh = smoke_q
		mi.material_override = sm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		_props.add_child(mi)
		_smoke_puffs.append({"mi": mi, "mat": sm, "phase": float(i) / 7.0, "drift": Vector3(randf_range(-0.04, 0.05), randf_range(0.28, 0.42), randf_range(-0.04, 0.04))})


func _snapshot_shop_lights() -> void:
	_shop_lights.clear()
	var lv := Game.level as ExportedLevel
	if lv == null:
		return
	for l: Light3D in lv.lights:
		if l == null or not is_instance_valid(l):
			continue
		var p := l.position
		if p.x > 8.0 and p.x < 21.0 and p.z > 4.0 and p.z < 18.0 and p.y < 4.5:
			_shop_lights.append([l, l.light_energy])


func _set_shop_lights(scale_k: float) -> void:
	for entry: Array in _shop_lights:
		var l: Light3D = entry[0]
		if l != null and is_instance_valid(l):
			l.light_energy = float(entry[1]) * scale_k


func _update_smoke() -> void:
	if not _smoke_on or _t_an == null or _t_an.wv == null:
		for s: Dictionary in _smoke_puffs:
			(s["mi"] as MeshInstance3D).visible = false
		return
	var origin := _t_an.wv.muzzle_world()
	var age_total := maxf(0.0, t - T_BANG)
	for s: Dictionary in _smoke_puffs:
		var mi: MeshInstance3D = s["mi"]
		var mat: StandardMaterial3D = s["mat"]
		var ph: float = s["phase"]
		var drift: Vector3 = s["drift"]
		var cycle := fmod(age_total * 0.55 + ph, 1.0)
		mi.visible = true
		var sway := sin((age_total * 2.4) + ph * TAU) * 0.045 * cycle
		mi.global_position = origin + Vector3(drift.x * cycle + sway, drift.y * cycle, drift.z * cycle + cos((age_total * 1.9) + ph * TAU) * 0.03 * cycle)
		mi.scale = Vector3.ONE * lerpf(0.35, 1.85, cycle)
		var alpha := sin(cycle * PI) * 0.58 * clampf(1.0 - maxf(0.0, age_total - 5.2) * 0.4, 0.30, 1.0)
		mat.albedo_color = Color(0.86, 0.88, 0.90, alpha)


# ---- Vignette + Full-Screen Blackout Overlay ----

func _ensure_overlay() -> void:
	if _overlay_layer != null:
		return
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 60
	add_child(_overlay_layer)

	_vig_rect = ColorRect.new()
	_vig_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vig_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vig_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = VIG_SHADER
	_vig_mat.shader = sh
	_vig_rect.material = _vig_mat
	_overlay_layer.add_child(_vig_rect)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_layer.add_child(_fade_rect)


func _set_black(a: float) -> void:
	if _fade_rect != null:
		_fade_rect.color.a = clampf(a, 0.0, 1.0)


func _set_vig(a: float) -> void:
	if _vig_mat != null:
		_vig_mat.set_shader_parameter(&"strength", clampf(a, 0.0, 1.0))


func _clear_overlay() -> void:
	if _overlay_layer != null:
		_overlay_layer.queue_free()
		_overlay_layer = null
		_vig_rect = null
		_vig_mat = null
		_fade_rect = null


# ---- Envelope helpers ----

static func _talk_env(windows: Array, tm: float) -> float:
	for w: Array in windows:
		var a: float = w[0]
		var b: float = w[1]
		if tm >= a and tm <= b:
			var edge := minf(seg(tm, a, a + 0.08), 1.0 - seg(tm, b - 0.08, b))
			var syl := 0.55 + 0.45 * absf(sin((tm - a) * 14.5))
			return edge * syl
	return 0.0


# ---- Lifecycle: play / skip / update / finish ----

func play(p_from_console: bool = false) -> void:
	if on or clerk == null:
		return
	if shop_tv != null and shop_tv.playing:
		shop_tv.stop()
	on = true
	_from_console = p_from_console
	t = 0.0
	_shot_fired = false
	_restored = false
	_skipping = false
	_smoke_on = false
	_t_key = ""

	_smg_idx = Weapons.index_of("legacy_smg")
	if _smg_idx < 0:
		_smg_idx = Weapons.index_of("smg")

	if _t_an == null:
		_build_tommy()
	if _props == null:
		_build_props()

	_snapshot_shop_lights()
	_set_shop_lights(1.0)

	# Lower camera near plane from Hub's 0.4m to 0.06m so extreme close-ups & SMG barrel never clip
	if Game.camera != null and Game.view != null:
		_prev_near = Game.camera.near
		_prev_far = Game.camera.far
		Game.view.set_clip(0.06, _prev_far)

	if Game.rig != null:
		_intro_pos = Game.rig.pos
		_intro_look = Game.rig.look
		_intro_fov = Config.fov

	_t_an.actor.visible = true
	_t_p.x = TOMMY_AT.x
	_t_p.y = TOMMY_AT.y
	_t_p.z = TOMMY_AT.z
	_t_p.yaw = PI / 2.0
	_t_p.armed = true
	_t_p.weapon_idx = _smg_idx
	_t_p.aiming = false
	_t_p.ads = false
	_t_p.aim_pitch = 0.0
	_t_p.aim_yaw = 0.0
	_t_p.rl_on = false
	_t_p.rl_kind = ""
	_t_p.rl_u = 0.0
	_set_face("cartoon_0")

	_wall_blood.visible = false
	_counter_blood.visible = false
	_front_drip.visible = false
	_red_light.light_energy = 0.0
	_key_light.light_energy = 0.0
	for s: Dictionary in _smoke_puffs:
		(s["mi"] as MeshInstance3D).visible = false

	# Park & hide the real player actor (and any live Scorpion Flail visual) while Tommy's puppet performs
	var pl := Game.player
	_prev_armed = pl.armed
	_prev_idx = pl.weapon_idx
	pl.sprinting = false
	pl.crouching = false
	pl.vx = 0.0
	pl.vz = 0.0
	pl.vy = 0.0
	pl.x = TOMMY_AT.x
	pl.y = TOMMY_AT.y
	pl.z = TOMMY_AT.z
	pl.yaw = PI / 2.0
	if Game.animator != null:
		_prev_actor_vis = Game.animator.actor.visible
		Game.animator.actor.visible = false
	if Game.fx != null and Game.fx.gad != null and Game.fx.gad.flail != null:
		_prev_flail_vis = Game.fx.gad.flail.visible
		Game.fx.gad.flail.visible = false

	# Position clerk behind counter for the lesson
	clerk.position = CLERK_AT
	clerk.rotation = Vector3(0.0, -PI / 2.0, 0.0)
	clerk.cine = {"lean": 0.45, "arm_fwd": 0.55, "blink": 0.0}
	clerk.update_at(0.0)

	# Prime Tommy puppet pose so first frame has the unloaded SMG drawn & settled
	for _i in 6:
		_t_an.update(0.05, _t_p)
	_set_mag_visible(false)

	_ensure_overlay()
	_set_black(0.0)
	_set_vig(0.0)
	enter_cine(true)
	shot(WIDE_POS, WIDE_LOOK, WIDE_FOV)

	var stream: AudioStream = load(AUDIO_PATH)
	if stream != null:
		_audio.stream = stream
		_audio.play()
	else:
		push_warning("gunshop_cutscene: missing audio " + AUDIO_PATH)


func skip() -> void:
	if not on or _skipping:
		return
	_skipping = true
	_audio.stop()
	_restore_world()
	_finish(false)


func _restore_world() -> void:
	if _restored:
		return
	_restored = true
	_smoke_on = false
	_set_shop_lights(1.0)
	_set_vig(0.0)
	if Game.view != null and Game.camera != null:
		Game.view.set_clip(_prev_near, _prev_far)
	if _t_an != null and is_instance_valid(_t_an.actor):
		_t_an.actor.visible = false
	if _wall_blood != null and is_instance_valid(_wall_blood):
		_wall_blood.visible = false
	if _counter_blood != null and is_instance_valid(_counter_blood):
		_counter_blood.visible = false
	if _front_drip != null and is_instance_valid(_front_drip):
		_front_drip.visible = false
	if _red_light != null and is_instance_valid(_red_light):
		_red_light.light_energy = 0.0
	if _key_light != null and is_instance_valid(_key_light):
		_key_light.light_energy = 0.0
	for s: Dictionary in _smoke_puffs:
		var smi := s["mi"] as MeshInstance3D
		if smi != null and is_instance_valid(smi):
			smi.visible = false
	if clerk != null and is_instance_valid(clerk):
		clerk.cine = {}
		clerk.position = CLERK_HOME
		clerk.rotation = Vector3(0.0, -PI / 2.0, 0.0)
		clerk.update_at(Time.get_ticks_msec() / 1000.0)
	var pl := Game.player
	if pl != null:
		pl.x = RESUME_AT.x
		pl.y = RESUME_AT.y
		pl.z = RESUME_AT.z
		pl.yaw = PI / 2.0
		pl.vx = 0.0
		pl.vz = 0.0
		pl.vy = 0.0
		pl.armed = _prev_armed
		pl.weapon_idx = _prev_idx
	if Game.animator != null and is_instance_valid(Game.animator.actor):
		Game.animator.actor.visible = _prev_actor_vis
		if pl != null:
			Game.animator.update(0.016, pl)
	if Game.fx != null and is_instance_valid(Game.fx) and Game.fx.gad != null and is_instance_valid(Game.fx.gad) and Game.fx.gad.flail != null and is_instance_valid(Game.fx.gad.flail):
		Game.fx.gad.flail.visible = _prev_flail_vis
	if Game.rig != null and pl != null:
		Game.rig.snap_to(pl)


func _finish(finished: bool) -> void:
	if not on:
		return
	on = false
	_audio.stop()
	_restore_world()
	_clear_overlay()
	leave_cine()
	if on_end.is_valid():
		on_end.call(finished, _from_console)


func update(dt: float) -> void:
	if not on:
		return
	dt = minf(dt, 0.05)

	# Keep cutscene clock locked to gunshop.wav (latency-compensated) while audio plays
	if _audio.playing and not _audio.stream_paused and t < T_RESTORE:
		var at := _audio.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		t = maxf(t, at) if at > 0.0 else t + dt
	else:
		t += dt

	# End phase: restore world & drop letterbox bars under full black at T_RESTORE, then fade smoothly into gameplay
	if t >= T_RESTORE:
		if not _restored:
			_audio.stop()
			_restore_world()
			leave_cine()
		var out_k := seg(t, T_RESTORE, T_END)
		_set_black(1.0 - ease_(out_k))
		if Game.rig != null:
			shot(Game.rig.pos, Game.rig.look, Config.fov)
		if t >= T_END:
			_finish(true)
		return

	# Gunshot event inside the black cut (51.05s)
	if not _shot_fired and t >= T_BANG:
		_shot_fired = true
		_wall_blood.visible = true
		_counter_blood.visible = true
		_front_drip.visible = true
		_smoke_on = true
		if _t_an != null and _t_an.wv != null:
			_t_an.wv.fire("legacy_smg", 1.2)

	# ---- Drive Tommy's unloaded start, mag insert, aim, and gross-up face ----
	_drive_tommy(dt)

	# ---- Drive Clerk's pose, screaming mouth, angry brows, blood tears, and dead slump ----
	_drive_clerk()

	# ---- Drive horror lighting & vignette (snaps cleanly back to bright fluorescent on Shot 7) ----
	_drive_lighting()

	# ---- Update muzzle smoke ----
	_update_smoke()

	# ---- Drive camera & blackout overlay ----
	_drive_camera()


func _drive_tommy(dt: float) -> void:
	var tp := _t_p
	var tommy_cu := (t >= T_SHOT3 and t < T_SHOT4) or (t >= T_SHOT5 and t < T_BLACK)
	var pos := TOMMY_CU_AT if tommy_cu else TOMMY_AT
	tp.x = pos.x
	tp.y = pos.y
	tp.z = pos.z
	tp.yaw = PI / 2.0
	tp.armed = true
	tp.weapon_idx = _smg_idx

	# Unloaded SMG (0..2.15s) -> lift loose mag into view (2.15..4.30s) -> raise & SLAM home on CLICK at 6.90s -> release at 7.15s (skipping bolt rack)
	if t >= 2.15 and t < 7.15:
		tp.rl_on = true
		tp.rl_kind = "mag"
		tp.rl_dur = 3.0
		tp.rl_empty = false
		if t < 4.30:
			tp.rl_u = lerpf(0.50, 0.62, ease_(seg(t, 2.15, 4.30)))
			tp.rl_ph = "pouch"
		elif t < 6.50:
			tp.rl_u = lerpf(0.62, 0.68, ease_(seg(t, 4.30, 6.50)))
			tp.rl_ph = "fetch"
		elif t < 6.92:
			tp.rl_u = lerpf(0.68, 0.775, ease_in(seg(t, 6.50, 6.92)))
			tp.rl_ph = "insert"
		else:
			tp.rl_u = 0.785
			tp.rl_ph = "insert"
		tp.rl_pu = tp.rl_u
	else:
		tp.rl_on = false
		tp.rl_kind = ""
		tp.rl_u = 0.0

	# Point the SMG straight at the clerk's face on "at the target" (~12.45s)
	# In Tommy's reverse close-ups (Shots 3 & 5), keep ADS off and aim slightly low/right so the gun is framed beside his torso without blocking his gross-up face
	if t >= 12.45:
		var k := ease_(seg(t, 12.45, 13.05))
		tp.aiming = true
		tp.ads = (t >= 12.65) and not tommy_cu
		var pitch_tgt := -0.05 if tommy_cu else (0.12 if t < T_SHOT7 else 0.05)
		tp.aim_pitch = lerpf(0.0, pitch_tgt, k)
		tp.aim_yaw = -0.10 if tommy_cu else 0.0
	else:
		tp.aiming = false
		tp.ads = false
		tp.aim_pitch = 0.0
		tp.aim_yaw = 0.0

	_t_an.update(dt, tp)

	# Keep the SMG magazine hidden before Tommy grabs it at 2.15s so the gun truly starts unloaded
	if t < 2.15:
		_set_mag_visible(false)

	# Snap into the hyperrealistic exaggerated cartoon gross-up face for Shots 3-5, back to goofy cartoon bean for Shot 7!
	if t >= T_SHOT3 and t < T_BLACK:
		_set_face("grossup")
	else:
		var t_talk := _talk_env(TOMMY_TALK, t)
		var mouth := 0 if t_talk < 0.12 else (1 if t_talk < 0.65 else 2)
		_set_face("cartoon_%d" % mouth)


func _drive_clerk() -> void:
	if clerk == null:
		return
	if _shot_fired:
		clerk.position = CLERK_DEAD_AT
		clerk.rotation = Vector3(0.0, -PI / 2.0, 0.0)
		clerk.cine = {
			"lean": 0.0,
			"slump": 1.0,
			"talk": 0.0,
			"rage": 0.0,
			"blink": 0.25,
			"bloodshot": 1.0,
			"blood_tears": 1.0,
			"mouth": 0.28,
			"brow": 0.0,
			"grim": 0.55,
			"shot": 1.0,
		}
		clerk.update_at(t)
		return

	clerk.position = CLERK_AT
	clerk.rotation = Vector3(0.0, -PI / 2.0, 0.0)
	var c_talk := _talk_env(CLERK_TALK, t)
	var lean := 0.45
	var rage := 0.0
	var bloodshot := 0.0
	var blood_tears := 0.0
	var blink := 0.0
	var head_pitch := 0.0
	var brow := 0.0
	var grim := 0.0
	var mouth := c_talk * 0.52

	if t < T_SHOT2:
		# Shot 1: calm instruction; two quick blinks before the unblinking stare begins
		lean = 0.45
		if t > 3.70 and t < 3.92:
			blink = sin(seg(t, 3.70, 3.92) * PI)
		elif t > 9.10 and t < 9.32:
			blink = sin(seg(t, 9.10, 9.32) * PI)
	elif t < T_SHOT3:
		# Shot 2: slow creeping lean, unblinking stare, escalating bloodshot veins, furrowed brows & horror contrast
		var u := seg(t, T_SHOT2, T_SHOT3)
		lean = lerpf(0.48, 0.72, u)
		bloodshot = ease_(seg(t, 21.0, 34.0))
		blood_tears = ease_(seg(t, 33.5, T_SHOT3)) * 0.20
		brow = ease_(seg(t, 22.0, T_SHOT3)) * 0.55
		grim = ease_(seg(t, 19.5, T_SHOT3)) * 0.75
		rage = ease_(seg(t, 24.0, T_SHOT3)) * 0.42
		mouth = c_talk * lerpf(0.55, 0.80, u)
	elif t < T_SHOT4:
		# Shot 3: off-screen screaming escalation
		lean = 0.76
		bloodshot = 1.0
		blood_tears = lerpf(0.35, 0.90, seg(t, T_SHOT3, T_SHOT4))
		brow = 0.85
		grim = 0.90
		rage = 0.75
		mouth = 0.85
	else:
		# Shot 4 & 5: peak meltdown screaming "KILL ME!!" with furious V-brows, gaping screaming mouth & crimson blood tears
		lean = 0.84
		bloodshot = 1.0
		blood_tears = 1.0
		brow = 1.0
		grim = 1.0
		rage = 1.0
		head_pitch = -0.05
		mouth = 0.72 + 0.28 * absf(sin(t * 21.0))

	clerk.cine = {
		"lean": lean,
		"slump": 0.0,
		"talk": c_talk,
		"rage": rage,
		"head_pitch": head_pitch,
		"arm_fwd": 0.52 + lean * 0.12,
		"blink": blink,
		"bloodshot": bloodshot,
		"blood_tears": blood_tears,
		"mouth": mouth,
		"brow": brow,
		"grim": grim,
		"shot": 0.0,
	}
	clerk.update_at(t)


func _drive_lighting() -> void:
	if t >= 19.5 and t < T_BLACK:
		var u := ease_(seg(t, 19.5, 47.0))
		# Dim the bright fluorescent overhead shop lamps so dramatic horror lighting & gross-up face details pop without blowing out
		_set_shop_lights(lerpf(1.0, 0.08, u))
		_red_light.light_energy = u * 1.15
		# Subtle side-raking key light so wrinkles, eye bags, brows, and blood tears read crisply without clipping to white
		if (t >= T_SHOT3 and t < T_SHOT4) or t >= T_SHOT5:
			_red_light.position = Vector3(15.55, 1.85, 10.15)
			_key_light.position = Vector3(15.30, 1.55, 9.60)
			_key_light.light_energy = lerpf(0.28, 0.42, u)
		else:
			_red_light.position = Vector3(16.90, 2.05, 10.0)
			_key_light.position = Vector3(17.10, 1.85, 9.75)
			_key_light.light_energy = lerpf(0.18, 0.32, u)
		_set_vig(lerpf(0.0, 0.72, u))
	else:
		# Shot 1 & Shot 7: harsh mundane bright gunshop lighting (zero vignette) for maximum deadpan contrast
		_set_shop_lights(1.0)
		_red_light.light_energy = 0.0
		_key_light.light_energy = 0.0
		_set_vig(0.0)


func _drive_camera() -> void:
	if t >= T_BLACK and t < T_SHOT7:
		_set_black(1.0)
	elif t >= T_FADE_OUT:
		_set_black(ease_(seg(t, T_FADE_OUT, T_RESTORE)))
	else:
		_set_black(0.0)

	var cf := clerk.head_world() if clerk != null else Vector3(17.75, 1.44, 10.5)
	var te := _tommy_eyes()

	if t < T_SHOT2:
		# SHOT 1: Wide side two-shot across the counter (brief smooth ease-in from gameplay camera on in-world trigger)
		if not _from_console and t < 0.38:
			var k := ease_(t / 0.38)
			shot(_intro_pos.lerp(WIDE_POS, k), _intro_look.lerp(WIDE_LOOK, k), lerpf(_intro_fov, WIDE_FOV, k))
		else:
			shot(WIDE_POS, WIDE_LOOK, WIDE_FOV)
	elif t < T_SHOT3:
		# SHOT 2: Relentless dead-center slow push-in on clerk's unblinking face (full head, brows, eyes & mouth framed)
		var u := seg(t, T_SHOT2, T_SHOT3)
		var dist := lerpf(1.55, 0.88, u)
		var pos := Vector3(cf.x - dist, cf.y - lerpf(0.04, 0.02, u), cf.z)
		var look := cf - Vector3(0.0, lerpf(0.04, 0.03, u), 0.0)
		var sh := pow(seg(u, 0.55, 1.0), 2.0) * 0.007
		if sh > 0.0:
			pos.y += sin(t * 49.0) * sh
			pos.z += cos(t * 43.0) * sh
		shot(pos, look, lerpf(38.0, 24.0, u))
	elif t < T_SHOT4:
		# SHOT 3: Storyboard medium-close-up slow push-in showing Tommy's propeller hat, ENTIRE hyperrealistic gross-up face, upper body & SMG
		var u := seg(t, T_SHOT3, T_SHOT4)
		var dist := lerpf(1.82, 1.28, u)
		var pos := Vector3(te.x + dist, te.y - lerpf(0.06, 0.04, u), te.z + lerpf(0.06, 0.03, u))
		var look := Vector3(te.x, te.y - lerpf(0.16, 0.11, u), te.z + lerpf(0.04, 0.02, u))
		shot(pos, look, lerpf(42.0, 32.0, u))
	elif t < T_SHOT5:
		# SHOT 4: Intense shaking close-up on clerk screaming "KILL ME!!" with furious brows, gaping mouth & blood tears
		var u := seg(t, T_SHOT4, T_SHOT5)
		var dist := lerpf(0.95, 0.72, u)
		var amp := 0.010 + 0.010 * u
		var sh := Vector3(0.0, (sin(t * 59.0) + sin(t * 37.0)) * 0.5 * amp, (cos(t * 53.0) + sin(t * 41.0)) * 0.5 * amp)
		var pos := Vector3(cf.x - dist, cf.y - 0.03, cf.z) + sh
		shot(pos, cf - Vector3(0.0, 0.04, 0.0) + sh * 0.35, lerpf(28.0, 22.0, u))
	elif t < T_BLACK:
		# SHOT 5: Rapid zoom from full gross-up face + upper body tightening into Tommy's full hyperrealistic face & bulging bloodshot eyes
		var u := ease_in(seg(t, T_SHOT5, T_BLACK))
		var dist := lerpf(1.26, 0.80, u)
		var amp := 0.005 + 0.010 * u
		var sh := Vector3(0.0, (sin(t * 63.0) + cos(t * 41.0)) * 0.5 * amp, (cos(t * 57.0) + sin(t * 47.0)) * 0.5 * amp)
		var z_off := lerpf(0.03, 0.0, u)
		var pos := Vector3(te.x + dist, te.y - lerpf(0.04, 0.02, u), te.z + z_off) + sh
		var look := Vector3(te.x, te.y - lerpf(0.11, 0.05, u), te.z + z_off) + sh * 0.25
		shot(pos, look, lerpf(32.0, 23.0, u))
	else:
		# SHOT 6 (under black) & SHOT 7: Exact return to Shot 1 wide side two-shot
		shot(WIDE_POS, WIDE_LOOK, WIDE_FOV)
