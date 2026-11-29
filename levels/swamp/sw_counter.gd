class_name SwCounter
extends CanvasLayer
## The swamp's crystal count on screen (levels/swamp/sw_crystals.gd): a magenta gem and a number in the top right, shown when the count changes and while hold() is on, faded out otherwise.
## (REBUILT 2026-11-27: the 2026-11-26 file was lost to the F: drive drop and its session log is unreadable. Same API as before: set_count, update, hold; the look is a plain stand-in.)

const MAGENTA := Color(1.0, 0.24, 0.78)
const SHOW := 3.0                # seconds the count stays up after it changes
const FADE := 0.6

var _box: HBoxContainer
var _gem: Label
var _num: Label
var _count := 0
var _show_t := 0.0
var _held := false
var _pop := 0.0


func _init() -> void:
	layer = 5
	name = "SwCounter"
	_box = HBoxContainer.new()
	_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_box.offset_left = -190.0
	_box.offset_right = -36.0
	_box.offset_top = 28.0
	_box.alignment = BoxContainer.ALIGNMENT_END
	_box.add_theme_constant_override("separation", 10)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	var f := CrtTheme.font(&"raj700")
	_gem = _label(f, 34, MAGENTA)
	_gem.text = "◆"
	_num = _label(f, 40, Color(1.0, 0.86, 0.95))
	_box.add_child(_gem)
	_box.add_child(_num)
	_box.modulate.a = 0.0


func _label(f: Font, size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.0, 0.05))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## The count; `show` brings it up for a few seconds with a pop (a crystal taken, a village paid).
func set_count(n: int, show: bool) -> void:
	_count = n
	_num.text = str(n)
	if show:
		_show_t = SHOW
		_pop = 1.0


## Kept on screen while on (near a village that wants crystals).
func hold(on: bool) -> void:
	_held = on


func update(dt: float) -> void:
	_show_t = maxf(0.0, _show_t - dt)
	_pop = maxf(0.0, _pop - dt * 3.0)
	var want := 1.0 if (_held or _show_t > 0.0) else 0.0
	_box.modulate.a = move_toward(_box.modulate.a, want, dt / FADE)
	var s := 1.0 + 0.35 * _pop * _pop
	_box.pivot_offset = _box.size * Vector2(1.0, 0.5)
	_box.scale = Vector2(s, s)
	_gem.modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.6, 1.3, 1.5), _pop)
