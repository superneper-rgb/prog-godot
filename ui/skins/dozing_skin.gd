class_name DozingSkin
extends DialogSkin
## THE DOZING HILLS' own look for the shared dialogue (the user's call, 2026-11-30: nobody owns the valley, so its talk does not come out of a foint-tech terminal).
## Soft, sleepy and hand-made, the Tenders' own: a cream quilt on a scalloped lilac band with a running stitch and a moon patch sewn over one corner (assets/ui/skins/dozing/panel.png,
## painted by tools/dozing_ui/build.py), the speaker's name on a sewn violet label, warm dark words in a round soft type (Fredoka), a bead for the button and a little moon that bobs
## once a line has been said. The talk prompt is a sewn cream label; a subtitle is a cream strip with the speaker and the words, and no TRANSLATED tag: nobody is translating anybody here.
## The level opts in with `var dialogue_skin := DozingSkin.new()` (levels/dozing_hills/dh_level.gd). Looks only: the same box, typing, voices and prompt as everywhere (ui/dialog_skin.gd).

const PANEL := preload("res://assets/ui/skins/dozing/panel.png")
const MOON := preload("res://assets/ui/skins/dozing/moon.png")
# panel.png as it is shown, 900 px wide (the picture is twice that; tools/dozing_ui/build.py has the same measures)
const SHOWN := Vector2(900.0, 220.0)
const QUILT := Rect2(35.0, 45.0, 830.0, 138.0)      # the cream quilt inside the cord
const TAB_AT := Vector2(58.0, 30.0)                 # the name label's left end, on the band's top edge

const INK := Color("4a3045")            # the words: a warm dark plum
const INK_DIM := Color("9b8aa6")
const INK_SOFT := Color("8c74b8")       # the hint beside the key
const VIOLET := Color("7e63c2")         # the name label (the elder's nightcap)
const VIOLET_LO := Color("5f479f")
const VIOLET_INK := Color("6a4fb4")     # a name on cream
const LILAC := Color("b7a2e8")
const CREAM := Color("fff8e8")
const THREAD := Color("fffaee")
const PEACH := Color("f6b497")
const SHADE := Color(0.23, 0.13, 0.36)
const BAR := Color("1b1029")            # the letterbox: the night's violet, not a screen's black
const BEADS := {"A": Color("7fc58a"), "B": Color("ee8c8c"), "X": Color("7fa4e8"), "Y": Color("f2c95f")}      # the pad's four buttons, as soft beads

var _tab: Tab = null
var _moon: Mark = null
var _sb_label: StyleBoxFlat
var _sb_sub: StyleBoxFlat
var _sb_key: StyleBoxFlat
var _sb_key_under: StyleBoxFlat


func _init() -> void:
	# made once, with the level (never mid-play)
	_sb_label = _cloth(CREAM, LILAC, 11, 2)
	_sb_label.shadow_color = Color(SHADE, 0.3)
	_sb_label.shadow_size = 5
	_sb_label.shadow_offset = Vector2(0.0, 2.0)
	_sb_sub = _cloth(Color(CREAM, 0.95), LILAC, 14, 2)
	_sb_sub.shadow_color = Color(SHADE, 0.22)
	_sb_sub.shadow_size = 3
	_sb_sub.shadow_offset = Vector2(0.0, 1.0)
	_sb_key = _cloth(Color("fffdf6"), LILAC, 6, 1)
	_sb_key_under = _cloth(LILAC.darkened(0.12), LILAC.darkened(0.12), 6, 0)


static func _cloth(bg: Color, edge: Color, radius: int, border: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.corner_detail = 8
	s.anti_aliasing = true
	s.set_border_width_all(border)
	s.border_color = edge
	return s


## A running stitch just inside a rounded rectangle: dashes along its four sides
static func _stitch(ci: CanvasItem, r: Rect2, corner: float, col: Color, width: float, dash: float) -> void:
	ci.draw_dashed_line(Vector2(r.position.x + corner, r.position.y), Vector2(r.end.x - corner, r.position.y), col, width, dash, true, true)
	ci.draw_dashed_line(Vector2(r.position.x + corner, r.end.y), Vector2(r.end.x - corner, r.end.y), col, width, dash, true, true)
	if r.size.y - corner * 2.0 >= dash:
		ci.draw_dashed_line(Vector2(r.position.x, r.position.y + corner), Vector2(r.position.x, r.end.y - corner), col, width, dash, true, true)
		ci.draw_dashed_line(Vector2(r.end.x, r.position.y + corner), Vector2(r.end.x, r.end.y - corner), col, width, dash, true, true)


# ---- the box ----

func dress(box: DialogBox) -> void:
	for bar: ColorRect in [box.bar_t, box.bar_b]:
		bar.color = BAR
		bar.add_child(Hem.new(bar == box.bar_b))
	box.screen.visible = false      # (no glass: the quilt is the picture)
	box.frame.texture = PANEL
	box.frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	box.name_lab.visible = false      # (the name is on the sewn label instead)
	_tab = Tab.new()
	box.panel.add_child(_tab)
	type(box.text_lab, CrtTheme.font(&"fred500"), 21, INK)
	box.text_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.text_lab.clip_text = true
	box.text_lab.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	box.hint_row.alignment = BoxContainer.ALIGNMENT_END
	box.hint_row.add_theme_constant_override(&"separation", 7)
	type(box.hint_lab, CrtTheme.font(&"fred500"), 15, INK_SOFT)
	box.key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.hint_lab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_moon = Mark.new(MOON)
	box.hint_row.add_child(_moon)


## The same place and width as the standard box (min(900 px, the window - 24), 9vh + 16 px up), a little lower because the picture has its own soft shadow under it
func layout(box: DialogBox, vp: Vector2, k: float) -> void:
	var w := minf(SHOWN.x, vp.x - 24.0)
	var s := w / SHOWN.x
	var h := SHOWN.y * s
	box.panel.size = Vector2(w, h)
	box.panel.position = Vector2((vp.x - w) * 0.5, vp.y - vp.y * 0.09 - 16.0 - h + 8.0 * s + (1.0 - k) * 12.0)
	var q := Rect2(QUILT.position * s, QUILT.size * s)
	box.text_lab.position = q.position + Vector2(26.0, 11.0) * s
	box.text_lab.size = q.size - Vector2(52.0, 18.0) * s      # (room for four lines)
	box.text_lab.label_settings.font_size = maxi(13, roundi(21.0 * s))
	box.text_lab.label_settings.line_spacing = 4.0 * s
	box.hint_row.size = Vector2(q.size.x * 0.5, 24.0)
	box.hint_row.position = Vector2(q.end.x - 22.0 * s - box.hint_row.size.x, q.end.y - 9.0 * s - 24.0)
	if is_instance_valid(_tab):
		_tab.place(TAB_AT * s, s)


func content(box: DialogBox, who: String, text: String, hint: String) -> void:
	if is_instance_valid(_tab):
		_tab.set_who(who)
	box.text_lab.text = text
	box.hint_lab.text = hint.substr(0, 1) + hint.substr(1).to_lower()      # "Skip", "Next", "Close", "Choose"
	box.hint_row.visible = hint != ""
	if hint != "":
		box.key.set_key("X", Inp.using_pad, 13)
	if is_instance_valid(_moon):
		_moon.visible = hint == "NEXT" or hint == "CLOSE"      # the line has been said: the little moon bobs


# ---- the sewn name label: violet cloth, a cream stitch along its long sides, a little askew ----
class Tab extends Control:
	var who := ""
	var s := 1.0
	var _at := Vector2.ZERO
	var _sb: StyleBoxFlat
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		rotation = deg_to_rad(-2.5)
		_sb = DozingSkin._cloth(DozingSkin.VIOLET, DozingSkin.VIOLET_LO, 8, 1)
		_sb.shadow_color = Color(DozingSkin.SHADE, 0.32)
		_sb.shadow_size = 4
		_sb.shadow_offset = Vector2(0.0, 2.0)
	func set_who(p_who: String) -> void:
		who = p_who
		visible = who != ""
		_fit()
	func place(at: Vector2, p_s: float) -> void:
		_at = at
		s = p_s
		_fit()
	func _fs() -> int:
		return maxi(10, roundi(15.0 * s))
	func _fit() -> void:
		var f := CrtTheme.font(&"fred600")
		size = Vector2(CrtTheme.text_w(f, who, _fs(), 1.2 * s) + 34.0 * s, 30.0 * s)
		pivot_offset = Vector2(0.0, size.y * 0.5)
		position = _at - pivot_offset
		_sb.set_corner_radius_all(maxi(3, roundi(8.0 * s)))
		queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_style_box(_sb, r)
		var inset := 4.5 * s
		for y: float in [inset, size.y - inset]:
			draw_dashed_line(Vector2(8.0 * s, y), Vector2(size.x - 8.0 * s, y), Color(DozingSkin.THREAD, 0.9), maxf(1.0, 1.5 * s), 5.0 * s, true, true)
		var f := CrtTheme.font(&"fred600")
		var tw := CrtTheme.text_w(f, who, _fs(), 1.2 * s) - 1.2 * s
		CrtTheme.draw_text(self, f, (size.x - tw) * 0.5, CrtTheme.baseline(f, _fs(), 0.0, size.y), who, _fs(), DozingSkin.CREAM, 1.2 * s)


# ---- the letterbox's edge: a row of scallops along each bar, the hem of a blanket drawn over the picture ----
class Hem extends Control:
	const R := 9.0
	var up := false      # (the bottom bar's stand upward)
	var _w := -1.0
	func _init(p_up: bool) -> void:
		up = p_up
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _ready() -> void:
		(get_parent() as Control).resized.connect(_follow)
		_follow()
	func _follow() -> void:
		var bar := get_parent() as Control
		visible = bar.size.y > 0.5
		position = Vector2(0.0, 0.0 if up else bar.size.y)
		if bar.size.x != _w:
			_w = bar.size.x
			queue_redraw()
	func _draw() -> void:
		var n := maxi(1, ceili(_w / (R * 1.84)))
		for i in n:
			draw_circle(Vector2((i + 0.5) * _w / n, 0.0), R, DozingSkin.BAR, true, -1.0, true)


# ---- the continue mark: a little gold moon, bobbing ----
class Mark extends Control:
	var tex: Texture2D
	var t := 0.0
	func _init(p_tex: Texture2D) -> void:
		tex = p_tex
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(20.0, 22.0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	func _process(dt: float) -> void:
		if is_visible_in_tree():
			t += dt
			queue_redraw()
	func _draw() -> void:
		draw_set_transform(Vector2(10.0, 11.0 + sin(t * 3.2) * 1.8), sin(t * 1.6) * 0.14)
		draw_texture_rect(tex, Rect2(-10.0, -10.0, 20.0, 20.0), false)


# ---- the key cap: the pad's button as a soft bead, the keyboard's key as a little cream patch ----

func key_size(k: String, pad: bool, fs: int) -> Vector2:
	if pad and BEADS.has(k):
		return Vector2(fs * 1.75, fs * 1.75)
	return Vector2(maxf(fs * 1.8, CrtTheme.text_w(CrtTheme.font(&"fred600"), k, fs) + 12.0), fs * 1.75)


func draw_key(c: Hud.VdKey) -> void:
	var f := CrtTheme.font(&"fred600")
	var w := c.size.x
	var h := c.size.y
	var y := CrtTheme.baseline(f, c.fs, 0.0, h)
	var tw := CrtTheme.text_w(f, c.k, c.fs)
	if c.pad and BEADS.has(c.k):
		var col: Color = BEADS[c.k]
		var o := Vector2(w, h) * 0.5
		var r := h * 0.5
		c.draw_circle(o, r, col.darkened(0.3), true, -1.0, true)
		c.draw_circle(o + Vector2(0.0, -0.8), r - 1.3, col, true, -1.0, true)
		c.draw_circle(o + Vector2(-r * 0.34, -r * 0.42), r * 0.2, Color(1, 1, 1, 0.55), true, -1.0, true)      # its shine
		c.draw_string(f, Vector2((w - tw) * 0.5, y - 0.5), c.k, HORIZONTAL_ALIGNMENT_LEFT, -1, c.fs, Color("4a3a10") if c.k == "Y" else Color.WHITE)
	else:
		c.draw_style_box(_sb_key_under, Rect2(0.0, 2.0, w, h - 2.0))
		c.draw_style_box(_sb_key, Rect2(0.0, 0.0, w, h - 2.0))
		c.draw_string(f, Vector2((w - tw) * 0.5, y - 1.0), c.k, HORIZONTAL_ALIGNMENT_LEFT, -1, c.fs, INK)


# ---- the talk prompt: a sewn cream label ----

func dress_prompt(hb: Hud.HintBox) -> void:
	hb.add_theme_constant_override(&"separation", 9)
	type(hb.lab, CrtTheme.font(&"fred600"), 16, INK, 1)


func prompt_color(cls: String) -> Color:
	return INK_DIM if cls.contains("dim") else INK


func draw_prompt(hb: Hud.HintBox) -> void:
	var pl := 13.0 if hb.key_box.visible else 18.0
	var r := Rect2(-pl, -8.0, hb.size.x + pl + 18.0, hb.size.y + 16.0)
	hb.draw_style_box(_sb_label, r)
	_stitch(hb, r.grow(-5.5), 7.0, Color(LILAC, 0.95), 1.5, 5.0)


# ---- a subtitle line: who, a peach bead, the words. No TRANSLATED tag ----

func sub_size(s: Hud.SubLine) -> Vector2:
	var w := CrtTheme.text_w(CrtTheme.font(&"fred600"), s.who, 15, 0.8) + 21.0 + CrtTheme.text_w(CrtTheme.font(&"fred500"), s.txt, 15)
	return Vector2(w + 32.0, 28.0)


func draw_sub(s: Hud.SubLine) -> void:
	var h := s.size.y
	s.draw_style_box(_sb_sub, Rect2(Vector2.ZERO, s.size))
	var fn := CrtTheme.font(&"fred600")
	var ft := CrtTheme.font(&"fred500")
	var y := CrtTheme.baseline(ft, 15, 0.0, h) - 0.5
	var x := CrtTheme.draw_text(s, fn, 16.0, y, s.who, 15, VIOLET_INK, 0.8) + 7.0
	s.draw_circle(Vector2(x + 2.5, h * 0.5 + 0.5), 2.5, PEACH, true, -1.0, true)
	CrtTheme.draw_text(s, ft, x + 13.0, y, s.txt, 15, INK)
