class_name DialogBox
extends Control
## The box NPC talk and cutscene subtitles share (JS #dlg + .dlgbar): a panel with the speaker's name, the typed text and the hint, and the letterbox bars. This is the one box: it holds the parts and how they come and go.
## How they look is a DialogSkin (ui/dialog_skin.gd): PROG's standard foint-tech panel with its green CRT screen, or the own look of the level in play (its `dialogue_skin`). Restyle it in a skin only; never make another subtitle box.
## A cutscene's lines do not use the box at all (user, 2026-12-02: it covered the bottom third of every shot): subtitle() shows the whole line as plain words with nothing behind them, no frame and no speaker's name. The box is for talking to somebody.

var skin: DialogSkin = null
# the parts a skin dresses and places (made bare by _build, and made again whenever the skin changes, so nothing of the last look is left on them)
var bar_t: ColorRect
var bar_b: ColorRect
var panel: Control
var screen: ColorRect           # behind the frame: the glass of a frame with a window in it
var frame: TextureRect          # the panel's picture, over the whole panel
var name_lab: Label
var text_lab: Label
var hint_row: HBoxContainer
var hint_lab: Label
var key: Hud.VdKey
var sub_lab: Label              # a cutscene's subtitle: plain words low on the screen (subtitle())
var _sub_on := false
var _sub_k := 0.0
var _sub_text := ""
var _bars_on := false
var _box_on := false
var _bar_k := 0.0
var _box_k := 0.0
var _cine := false
var _said: Array[String] = []      # what was last put in the box: who, text, hint (empty until something has been)
var _terminal: SigilTerminal = null      # the Sigil's talk is shown on the SchleedTech terminal, close up, in place of the box
var _term_on := false


func _init() -> void:
	name = "DialogBox"
	CrtTheme.full(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_reskin()
	resized.connect(_layout)
	set_process(false)


## The level in play may have its own look (DialogSkin.active): it is taken up when the bars or the box next come up, and the standard one the same way once that level has left
func _reskin() -> void:
	var s := DialogSkin.active()
	if s == skin:
		return
	skin = s
	_build()
	skin.dress(self)
	skin.dress_plain(self)
	if not _said.is_empty():
		skin.content(self, _said[0], _said[1], _said[2])
	_layout()


## The parts, bare: the two bars, then the panel with its glass, its picture, the name, the text and the hint row (a key and a word)
func _build() -> void:
	for old: Control in [bar_t, bar_b, panel, sub_lab]:
		if old != null:
			remove_child(old)
			old.queue_free()
	bar_t = _bar()
	bar_b = _bar()
	panel = Control.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	move_child(bar_t, 0)      # (under the Sigil's terminal, which comes later)
	move_child(bar_b, 1)
	move_child(panel, 2)
	screen = ColorRect.new()
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(screen)
	frame = TextureRect.new()
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(frame)
	name_lab = _label()
	panel.add_child(name_lab)
	text_lab = _label()
	panel.add_child(text_lab)
	hint_row = HBoxContainer.new()
	hint_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(hint_row)
	key = Hud.VdKey.new()
	key.skin = skin
	hint_row.add_child(key)
	hint_lab = _label()
	hint_row.add_child(hint_lab)
	panel.visible = _box_on or _box_k > 0.0
	panel.modulate.a = _box_k
	sub_lab = _label()
	add_child(sub_lab)
	move_child(sub_lab, 3)
	sub_lab.text = _sub_text
	sub_lab.visible = _sub_on or _sub_k > 0.0
	sub_lab.modulate.a = _sub_k


func _bar() -> ColorRect:
	var b := ColorRect.new()
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(b)
	return b


func _label() -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _layout() -> void:
	if panel == null:
		return
	var vp := size
	skin.layout(self, vp, _box_k)
	var bh := vp.y * (0.125 if _cine else 0.09) * _bar_k
	skin.layout_plain(self, vp, bh)
	bar_t.position = Vector2.ZERO
	bar_t.size = Vector2(vp.x, bh)
	bar_b.position = Vector2(0.0, vp.y - bh)
	bar_b.size = Vector2(vp.x, bh)


## body.dlg: the letterbox slides in. cine: the deeper bars of a cutscene.
func set_bars(on: bool, cine: bool = false) -> void:
	if on:
		_reskin()
	_bars_on = on
	_cine = cine
	set_process(true)


## A talker with `terminal: true` (the Sigil): its lines go to the terminal close-up (ui/sigil_terminal.gd) instead of the box, for as long as this is on
func set_terminal(on: bool) -> void:
	if on == _term_on:
		return
	if on and _terminal == null:
		_terminal = SigilTerminal.new()
		add_child(_terminal)
	_term_on = on
	if _terminal != null:
		_terminal.open(on)


## #dlg.on
func show_box(on: bool) -> void:
	if _term_on and on:
		return
	if on:
		_reskin()
	_box_on = on
	if on:
		panel.visible = true
	set_process(true)


func set_content(who: String, text: String, hint: String) -> void:
	if _term_on:
		_terminal.set_content(who, text, hint)
		return
	_said = [who, text, hint]
	skin.content(self, who, text, hint)


## A cutscene's subtitle: the whole line at once, plain words low on the screen ("" takes it away). Every cutscene's lines go here, never into the box.
func subtitle(text: String) -> void:
	if text != "":
		_reskin()
		_sub_text = text
		sub_lab.text = text
		sub_lab.visible = true
	_sub_on = text != ""
	set_process(true)


func _process(dt: float) -> void:
	# CSS: bars height .55s cubic-bezier(.2,.7,.2,1), the box opacity .25s and transform .3s
	_bar_k = move_toward(_bar_k, 1.0 if _bars_on else 0.0, dt / 0.35)
	_box_k = move_toward(_box_k, 1.0 if _box_on else 0.0, dt / 0.25)
	panel.modulate.a = _box_k
	if _box_k <= 0.0 and not _box_on:
		panel.visible = false
	_sub_k = move_toward(_sub_k, 1.0 if _sub_on else 0.0, dt / 0.1)
	sub_lab.modulate.a = _sub_k
	if _sub_k <= 0.0 and not _sub_on:
		sub_lab.visible = false
	_layout()
	if is_equal_approx(_bar_k, 1.0 if _bars_on else 0.0) and is_equal_approx(_box_k, 1.0 if _box_on else 0.0) and is_equal_approx(_sub_k, 1.0 if _sub_on else 0.0):
		set_process(false)
