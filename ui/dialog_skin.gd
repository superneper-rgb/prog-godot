class_name DialogSkin
extends RefCounted
## The look of the one shared dialogue, in one object its pieces read: the box with its name plate, typed text and continue hint (ui/dialog_box.gd), the talk prompt with its key cap, and the subtitle line (ui/hud.gd).
## This class is PROG's standard look exactly as it always was (the foint-tech terminal and its phosphor green, the chamfered prompt, the TRANSLATED tag). A level's own skin extends it and overrides the parts it wants (ui/skins/).
## A level opts in with one line on its Level node: `var dialogue_skin := SomeSkin.new()`. The box, the prompt and the subtitle ask active() whenever they come up, the way fx asks a level for `gentle`: the skin comes in with the level and is dropped when it has left.
## A skin is looks only. What is said, the typing, the voices, the shot and the rules of the prompt stay in core/dialogue.gd and core/doors.gd, and PROG's HUD is none of its business. Never a second box.

const FRAME := preload("res://assets/ui/dialog-frame.webp")
const PH := Color("7dff9c")
const ASPECT := 1972.0 / 383.0
const SUB_FS := 14
const SUB_SP := 1.12

static var _standard: DialogSkin = null


## PROG's standard look
static func standard() -> DialogSkin:
	if _standard == null:
		_standard = DialogSkin.new()
	return _standard


## The skin in force right now: the level's own (`dialogue_skin` on its Level node), or the standard one
static func active() -> DialogSkin:
	var lv: Level = Game.level
	var s: Variant = lv.get(&"dialogue_skin") if lv != null else null
	return (s as DialogSkin) if s is DialogSkin else standard()


## A Label's type, made as CrtTheme.label makes it (a label's settings are replaced whole when its skin changes)
static func type(l: Label, f: Font, size: int, color: Color, sp: int = 0) -> void:
	var ls := LabelSettings.new()
	if sp != 0:
		var v := FontVariation.new()
		if f is FontVariation:      # (a variation of a variation loses the inner one's weight: copy it and space the copy)
			v = f.duplicate() as FontVariation
		else:
			v.base_font = f
		v.spacing_glyph = sp
		f = v
	ls.font = f
	ls.font_size = size
	ls.font_color = color
	l.label_settings = ls


# ---- the box (ui/dialog_box.gd): its parts are bare and newly made when this is called ----

## The parts take this look: the frame's picture, the glass behind it, the type of the name, the text and the hint, the letterbox bars
func dress(box: DialogBox) -> void:
	box.bar_t.color = Color.BLACK
	box.bar_b.color = Color.BLACK
	# #dlg::before, ::after: the screen's green glow and scan lines
	box.screen.color = Color(0.02, 0.1, 0.05, 0.62)
	box.frame.texture = FRAME
	var f := CrtTheme.font(&"raj600")
	type(box.name_lab, f, 11, PH, 1)
	box.name_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.name_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.name_lab.clip_text = true
	type(box.text_lab, f, 16, PH, 1)
	box.text_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.text_lab.clip_text = true
	box.text_lab.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	box.hint_row.alignment = BoxContainer.ALIGNMENT_END
	box.hint_row.add_theme_constant_override(&"separation", 6)
	type(box.hint_lab, f, 12, Color(125.0 / 255.0, 1.0, 156.0 / 255.0, 0.65), 2)


## Where the parts sit, for a window of size vp. k: 0 as the box comes in .. 1 when it is up. CSS sizes are in percent of the panel: width min(900 px, viewport - 24), bottom 9vh + 16 px.
func layout(box: DialogBox, vp: Vector2, k: float) -> void:
	var w := minf(900.0, vp.x - 24.0)
	var h := w / ASPECT
	box.panel.size = Vector2(w, h)
	box.panel.position = Vector2((vp.x - w) * 0.5, vp.y - vp.y * 0.09 - 16.0 - h + (1.0 - k) * 12.0)
	box.screen.position = Vector2(w * 0.077, h * 0.167)
	box.screen.size = Vector2(w * (1.0 - 0.077 - 0.072), h * (1.0 - 0.167 - 0.154))
	box.name_lab.position = Vector2(w * 0.088, h * 0.05)
	box.name_lab.size = Vector2(w * 0.104, h * 0.094)
	box.text_lab.position = Vector2(w * 0.102, h * 0.19)
	box.text_lab.size = Vector2(w * (1.0 - 0.102 - 0.096), h * (1.0 - 0.19 - 0.22))
	box.hint_row.position = Vector2(w * 0.5, h * (1.0 - 0.165) - 18.0)
	box.hint_row.size = Vector2(w * (1.0 - 0.5 - 0.096), 18.0)
	box.name_lab.add_theme_font_size_override(&"font_size", maxi(8, int(w * 0.0105 * 1.25)))
	box.text_lab.add_theme_font_size_override(&"font_size", maxi(11, int(w * 0.013 * 1.5)))
	box.hint_lab.add_theme_font_size_override(&"font_size", maxi(9, int(w * 0.0115 * 1.25)))


## A line (or as much of it as has been typed) goes in: who says it, the text, and the hint beside the key ("" = no hint, a cutscene's line)
func content(box: DialogBox, who: String, text: String, hint: String) -> void:
	box.name_lab.text = who
	box.text_lab.text = text
	box.hint_lab.text = hint
	box.hint_row.visible = hint != ""
	if hint != "":
		box.key.set_key("X", Inp.using_pad)


# ---- a cutscene's subtitle (DialogBox.subtitle): plain words, nothing behind them ----
# The user's call for every cutscene (2026-12-02): "no black box, transparent background basic subtitles no crt monitor or
# anything else", because the box covered the bottom third of each shot. So this is deliberately not Phosphor CRT.

## Its type: an off-white sans with a dark edge, so it reads over a letterbox bar and over the picture alike
func dress_plain(box: DialogBox) -> void:
	var ls := LabelSettings.new()
	ls.font = CrtTheme.font(&"raj600")
	ls.font_size = 30
	ls.font_color = Color("f2f1ea")
	ls.outline_size = 6
	ls.outline_color = Color(0.0, 0.0, 0.0, 0.92)
	box.sub_lab.label_settings = ls
	box.sub_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.sub_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.sub_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## Where it sits, for a window of size vp with letterbox bars bar_h tall: two lines' room, centred inside the lower bar when the bar is deep enough to hold it (a cutscene's bars are), so it covers none of the picture; otherwise just above the bottom edge.
func layout_plain(box: DialogBox, vp: Vector2, bar_h: float) -> void:
	var fs := maxi(13, int(roundf(vp.y * 0.034)))
	var ls := box.sub_lab.label_settings
	if ls.font_size != fs:
		ls.font_size = fs
		ls.outline_size = maxi(3, int(roundf(float(fs) * 0.2)))
	var w := minf(vp.x - 48.0, vp.x * 0.74)
	var h := float(fs) * 2.6
	var y := vp.y - bar_h * 0.5 - h * 0.5
	if bar_h < h:
		y = vp.y - maxf(bar_h, vp.y * 0.035) - h
	box.sub_lab.position = Vector2((vp.x - w) * 0.5, y)
	box.sub_lab.size = Vector2(w, h)


# ---- the key cap in a prompt (Hud.VdKey; JS vdKey): the keyboard's chamfered key, or the pad's round coloured button ----

func key_size(k: String, pad: bool, fs: int) -> Vector2:
	var f := CrtTheme.font(&"raj600")
	if pad:
		return Vector2(maxf(fs * 1.8, CrtTheme.text_w(f, k, fs) + 10.0), fs * 1.8) if not (k in ["A", "B", "X", "Y"]) else Vector2(fs * 1.8, fs * 1.8)
	return Vector2(maxf(fs * 1.9, CrtTheme.text_w(f, k, fs) + 12.0), fs * 1.75)


func draw_key(c: Hud.VdKey) -> void:
	var f := CrtTheme.font(&"raj600")
	var w := c.size.x
	var h := c.size.y
	var y := CrtTheme.baseline(f, c.fs, 0.0, h)
	var tw := CrtTheme.text_w(f, c.k, c.fs)
	if c.pad:
		var col := Color("5b6672")
		var ink := Color.WHITE
		match c.k:
			"A":
				col = Color("2e9e4a")
			"B":
				col = Color("c8392d")
			"X":
				col = Color("2d6fd0")
			"Y":
				col = Color("cfa21c")
				ink = Color("1a1400")
		if c.k in ["A", "B", "X", "Y"]:
			c.draw_circle(Vector2(w, h) * 0.5, h * 0.5, col, true, -1.0, true)
		else:
			c.draw_style_box(CrtTheme.panel(col, 4), Rect2(Vector2.ZERO, Vector2(w, h)))
		c.draw_string(f, Vector2((w - tw) * 0.5, y), c.k, HORIZONTAL_ALIGNMENT_LEFT, -1, c.fs, ink)
	else:
		# clip-path: polygon(3px 0, 100% 0, 100% calc(100% - 3px), calc(100% - 3px) 100%, 0 100%, 0 3px)
		var ch := 3.0
		c.draw_colored_polygon(PackedVector2Array([Vector2(ch, 0), Vector2(w, 0), Vector2(w, h - ch), Vector2(w - ch, h), Vector2(0, h), Vector2(0, ch)]), Color("dfeaf2"))
		c.draw_string(f, Vector2((w - tw) * 0.5, y), c.k, HORIZONTAL_ALIGNMENT_LEFT, -1, c.fs, Color("081018"))


# ---- the near-interact prompt (Hud.HintBox, #shophint): "X TALK — NAME", a door's label, a shop's ----

func dress_prompt(hb: Hud.HintBox) -> void:
	hb.add_theme_constant_override(&"separation", 10)
	type(hb.lab, CrtTheme.font(&"raj600"), 15, Color("e2edf5"), 2)


## The colour of its words. cls: "", armor, closed, talk, plasmid, drop, drop dim
func prompt_color(cls: String) -> Color:
	var col := Color("e2edf5")
	if cls.begins_with("drop"):
		col = Color("8f9cab") if cls.contains("dim") else Color("e6eef6")
	return col


func draw_prompt(hb: Hud.HintBox) -> void:
	var cls := hb.cls
	var w := hb.size.x
	var h := hb.size.y
	var pl := 8.0
	var pr := 18.0
	var r := Rect2(-pl, -7.0, w + pl + pr, h + 14.0)
	if cls.begins_with("drop"):
		pr = 16.0
		r = Rect2(-pl if not cls.contains("dim") else -16.0, -7.0, w + (pl if not cls.contains("dim") else 16.0) + pr, h + 14.0)
		hb.draw_style_box(CrtTheme.panel(Color(8.0 / 255.0, 10.0 / 255.0, 12.0 / 255.0, 0.55), 12, Color(1, 1, 1, 0.12)), r)
		return
	var hc := Color(54.0 / 255.0, 224.0 / 255.0, 1.0, 0.6)
	match cls:
		"armor":
			hc = Color(1.0, 182.0 / 255.0, 39.0 / 255.0, 0.7)
		"closed":
			hc = Color(1.0, 120.0 / 255.0, 100.0 / 255.0, 0.5)
			r = Rect2(-18.0, -7.0, w + 36.0, h + 14.0)
		"talk":
			hc = Color(123.0 / 255.0, 227.0 / 255.0, 74.0 / 255.0, 0.7)
		"plasmid":
			hc = Color(1.0, 154.0 / 255.0, 46.0 / 255.0, 0.75)
	# clip-path: polygon(10px 0, 100% 0, 100% calc(100% - 10px), calc(100% - 10px) 100%, 0 100%, 0 10px), inset 1 px edge
	var c := 10.0
	var a := r.position
	var e := r.end
	var pts := PackedVector2Array([Vector2(a.x + c, a.y), Vector2(e.x, a.y), Vector2(e.x, e.y - c), Vector2(e.x - c, e.y), Vector2(a.x, e.y), Vector2(a.x, a.y + c), Vector2(a.x + c, a.y)])
	hb.draw_colored_polygon(pts.slice(0, 6), Color(6.0 / 255.0, 12.0 / 255.0, 18.0 / 255.0, 0.84))
	hb.draw_polyline(pts, hc, 1.0, true)


# ---- a subtitle line (Hud.subtitle): who, the TRANSLATED tag on speech that was not in the player's tongue, the words ----

func sub_size(s: Hud.SubLine) -> Vector2:
	var f := CrtTheme.font(&"monob")
	var w := CrtTheme.text_w(f, s.who, SUB_FS, SUB_SP) + 8.0 + CrtTheme.text_w(f, s.txt, SUB_FS, SUB_SP)
	if s.xl:
		w += CrtTheme.text_w(f, "TRANSLATED", 9, 1.26) + 8.0 + 8.0
	return Vector2(w + 24.0 + 3.0, roundf(SUB_FS * 1.3) + 6.0)


func draw_sub(s: Hud.SubLine) -> void:
	var h := s.size.y
	s.draw_rect(Rect2(0, 0, s.size.x, h), Color(6.0 / 255.0, 10.0 / 255.0, 16.0 / 255.0, 0.72))
	s.draw_rect(Rect2(0, 0, 3, h), Color("7be34a") if s.named else Color("ff5a4a"))
	var f := CrtTheme.font(&"monob")
	var y := CrtTheme.baseline(f, SUB_FS, 0.0, h)
	var x := CrtTheme.draw_text(s, f, 15.0, y, s.who, SUB_FS, Color("ff8f7a"), SUB_SP) + 8.0
	if s.xl:
		var tw := CrtTheme.text_w(f, "TRANSLATED", 9, 1.26)
		s.draw_rect(Rect2(x, y - 11.0, tw + 8.0, 12.0), Color(123.0 / 255.0, 227.0 / 255.0, 74.0 / 255.0, 0.85))
		CrtTheme.draw_text(s, f, x + 4.0, y - 2.0, "TRANSLATED", 9, Color("0b1408"), 1.26)
		x += tw + 16.0
	CrtTheme.draw_text(s, f, x, y, s.txt, SUB_FS, Color("cfeec0") if s.xl else Color("e6f2fb"), SUB_SP)
