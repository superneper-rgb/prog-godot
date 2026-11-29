class_name RastaFilter
extends CanvasLayer
## A cheap phone face filter (user, 2026-11-19: "what looks like a shitty rastafari snapchat filter pop up on his face"), for Sambo's fake-accent sponsor line seen through his
## selfie stick: a slouchy red-gold-green knit tam, dreadlocks drawn as wobbly sausages, and a crooked "YA MON!!" sticker, flat 2D over the picture, no antialiasing. It pops in with an
## overshoot and a flash, tracks the face late (it lags and swims behind the head), and now and then loses it for a moment and jumps. show_on(face_fn) starts it; off() pops it away.
## `face_fn` returns [screen centre of the face, pixels per metre there] (or [] while the face is off screen). A level owns it as a child: it goes with the level.

const RED := Color(0.86, 0.1, 0.12)
const GOLD := Color(1.0, 0.8, 0.08)
const GREEN := Color(0.06, 0.62, 0.22)
const BLACK := Color(0.06, 0.05, 0.05)
const DREAD := Color(0.24, 0.15, 0.08)
const DREAD_HI := Color(0.4, 0.27, 0.14)
const N_DREADS := 7          # each side

var _c: Control
var _face_fn := Callable()
var _on := false
var _k := 0.0                # the pop: 0 gone, 1 in
var _t := 0.0
var _at := Vector2.ZERO      # where it thinks the face is (late)
var _ppm := 0.0              # its idea of the face's size (pixels per metre)
var _glitch := Vector2.ZERO
var _glitch_t := 0.0
var _next_glitch := 1.0
var _flash := 0.0
var _seen := false
var _rng := RandomNumberGenerator.new()
var _font: FontFile


func _init() -> void:
	layer = 5      # (under the stream camera's frame, StreamChat's layer 6: it is in the picture)
	name = "RastaFilter"
	_rng.seed = 7
	_font = load("res://assets/fonts/Rajdhani-Bold.ttf")
	_c = Control.new()
	_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_c.draw.connect(_draw)
	add_child(_c)
	visible = false


func show_on(face_fn: Callable) -> void:
	_face_fn = face_fn
	if _on:
		return
	_on = true
	_k = 0.0
	_t = 0.0
	_seen = false
	_flash = 1.0
	visible = true


func off() -> void:
	_on = false


func _process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	_k = move_toward(_k, 1.0 if _on else 0.0, dt * (4.0 if _on else 7.0))
	_flash = maxf(0.0, _flash - dt * 4.0)
	if not _on and _k <= 0.0:
		visible = false
		return
	var f: Array = _face_fn.call() if not _face_fn.is_null() else []
	if f.size() == 2:
		var want: Vector2 = f[0]
		var ppm: float = f[1]
		if not _seen:
			_at = want
			_ppm = ppm
			_seen = true
		var a := 1.0 - exp(-dt * 7.0)      # (late: a cheap tracker swims behind the face)
		_at = _at.lerp(want, a)
		_ppm = lerpf(_ppm, ppm, a)
	_next_glitch -= dt
	if _next_glitch <= 0.0:      # it loses the face for a moment
		_next_glitch = _rng.randf_range(0.7, 1.6)
		_glitch_t = _rng.randf_range(0.08, 0.2)
		_glitch = Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.6, 0.6)) * _ppm * 0.09
	_glitch_t -= dt
	_c.queue_redraw()


## The pop: overshoot in, quick shrink out
func _pop() -> float:
	if _on:
		var u := clampf(_k, 0.0, 1.0) - 1.0      # (ease out back)
		return 1.0 + 2.70158 * u * u * u + 1.70158 * u * u
	return _k


func _draw() -> void:
	if not _seen:
		return
	var s := _ppm * maxf(0.0, _pop())
	if s <= 1.0:
		return
	var off := _glitch if _glitch_t > 0.0 else Vector2.ZERO
	var c := _at + off
	var rot := sin(_t * 2.3) * 0.05 + (0.12 if _glitch_t > 0.0 else 0.0)
	_c.draw_set_transform(c, rot, Vector2.ONE)
	# ---- the dreads: behind the face's sides, from under the tam to past the chin
	var top := -0.11 * s
	for side: float in [-1.0, 1.0]:
		for i in N_DREADS:
			var u := float(i) / float(N_DREADS - 1)
			var x0 := side * (0.07 + 0.07 * u) * s
			var L := (0.26 + 0.1 * sin(float(i) * 2.7 + side)) * s
			var pts := PackedVector2Array()
			for j in 7:
				var v := float(j) / 6.0
				var sway := sin(_t * 3.1 + float(i) * 0.9 + v * 2.0) * 0.012 * s * v
				pts.append(Vector2(x0 + side * v * 0.03 * s + sway, top + 0.02 * s + v * L))
			var w := maxf(2.0, 0.026 * s)
			_c.draw_polyline(pts, DREAD, w, false)
			_c.draw_polyline(pts, DREAD_HI, maxf(1.0, w * 0.3), false)
			_c.draw_circle(pts[pts.size() - 1], w * 0.55, DREAD)
	# ---- the tam: a slouchy knit dome in bands, puffed back and to one side, a black band round the brim
	var dome := PackedVector2Array()
	var cx := 0.025 * s
	var by := top + 0.03 * s
	for i in 25:
		var a := PI + PI * float(i) / 24.0
		dome.append(Vector2(cx + cos(a) * 0.2 * s + sin(a * 2.0) * 0.015 * s, by + sin(a) * 0.19 * s))
	dome.append(Vector2(cx + 0.2 * s, by + 0.035 * s))
	dome.append(Vector2(cx - 0.2 * s, by + 0.035 * s))
	var bands := [GREEN, GOLD, RED, GREEN]
	var y0 := by - 0.2 * s
	var hb := 0.21 * s / float(bands.size())
	for i in bands.size():
		var r := PackedVector2Array([Vector2(-0.4 * s, y0 + hb * i), Vector2(0.4 * s, y0 + hb * i), Vector2(0.4 * s, y0 + hb * (i + 1) + 1.0), Vector2(-0.4 * s, y0 + hb * (i + 1) + 1.0)])
		for poly: PackedVector2Array in Geometry2D.intersect_polygons(dome, r):
			_c.draw_colored_polygon(poly, bands[i])
	_c.draw_rect(Rect2(cx - 0.205 * s, by - 0.005 * s, 0.41 * s, 0.05 * s), BLACK)
	_c.draw_polyline(dome, Color(0, 0, 0, 0.8), maxf(1.0, 0.006 * s), false)
	_c.draw_circle(Vector2(cx + 0.02 * s, y0 + 0.01 * s), 0.025 * s, RED)      # (the bobble)
	# ---- the sticker: crooked, bouncing, outlined
	var fs := int(clampf(0.12 * s, 14.0, 160.0))
	var bounce := absf(sin(_t * 5.0)) * 0.03 * s
	_c.draw_set_transform(c + Vector2(0.17 * s, 0.2 * s - bounce), rot - 0.25, Vector2.ONE)
	_c.draw_string_outline(_font, Vector2.ZERO, "YA MON!!", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(3, fs / 7), BLACK)
	_c.draw_string(_font, Vector2.ZERO, "YA MON!!", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GOLD)
	# ---- the pop's flash ring
	if _flash > 0.0:
		_c.draw_set_transform(c, 0.0, Vector2.ONE)
		_c.draw_arc(Vector2.ZERO, (0.3 + (1.0 - _flash) * 0.3) * s, 0.0, TAU, 32, Color(1, 1, 1, _flash), maxf(2.0, 0.02 * s), false)
		for i in 8:
			var a := TAU * float(i) / 8.0 + 0.3
			var r0 := (0.32 + (1.0 - _flash) * 0.35) * s
			_c.draw_line(Vector2(cos(a), sin(a)) * r0, Vector2(cos(a), sin(a)) * (r0 + 0.06 * s), Color(1, 0.95, 0.5, _flash), maxf(2.0, 0.015 * s), false)
	_c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
