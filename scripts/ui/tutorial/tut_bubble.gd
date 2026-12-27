# Tekst rozmowy na papierze: pisany litera po literze (klik = cały od razu, drugi = DALEJ).
# Wysokość liczy z pełnego tekstu, więc nic nie skacze przy pisaniu. „Ogranicz ruch”: cały tekst od razu.
# `say` – nowa kwestia, `aside` – kwestia na chwilę (potem wraca poprzednia).
extends Control

signal next_pressed

const ART := preload("res://scripts/ui/tutorial/tut_art.gd")
const BUTTON := preload("res://scripts/ui/tutorial/tut_button.gd")
const FOOT_GAP := 12.0
const MIN_H := 160.0
const HANG_UP := "UI_TUT_HANG_UP"  # koniec rozmowy: czerwona słuchawka zamiast napisu

var next: Control
var width := 372.0
var _px := 22
var _id := &""
var _bg: NinePatchRect
var _label: Label
var _text := ""
var _back := ""  # kwestia, która wróci po wtrąconej linii
var _back_t := 0.0
var _shown := 0.0
var _foot := true
var _next_on := false
var _next_label := ""


func _init(id: StringName, w := 372.0, font_px := 22) -> void:
	name = "Bubble"
	_id = id
	width = w
	_px = font_px
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bg = ART.bubble(id)
	add_child(_bg)
	_label = ART.typed("", font_px, Pal.VOID, Rect2(), false, true)
	_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	add_child(_label)
	next = BUTTON.printed(tr("UI_TUT_NEXT"), 26 if font_px > 24 else 20)
	next.pressed.connect(func() -> void: next_pressed.emit())
	add_child(next)
	next.visible = false


## Bez przycisków (pożegnanie).
func no_buttons() -> void:
	_foot = false
	next.visible = false


func say(text: String, instant := false) -> void:
	_back = ""
	_put(text, instant)


func aside(text: String, seconds: float) -> void:
	if _back == "":
		_back = _text
	_back_t = seconds
	_put(text, false)


func set_next(on: bool, key: String) -> void:
	var t := tr(key) if key != "" else ""
	if on == _next_on and t == _next_label:
		return
	_next_on = on
	_next_label = t
	next.visible = on and _foot
	if key == HANG_UP:
		next.show_art(&"tut_btn_hang_up", t)
	else:
		next.show_text(t, _next_kind())
	_layout()


func _next_kind() -> int:
	return BUTTON.Kind.PAPER


func typing() -> bool:
	return _shown < float(_text.length())


func finish() -> void:
	_shown = float(_text.length())
	_label.visible_characters = -1


func _put(text: String, instant: bool) -> void:
	_text = text
	_label.text = text
	_shown = 0.0
	_label.visible_characters = 0
	if instant or Settings.reduce_motion:
		finish()
	_layout()


## Wysokość całej kwestii przy szerokości `w`.
func text_height(w: float) -> float:
	var f := _label.get_theme_font(&"font")
	var h := ceilf(f.get_multiline_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, w, _px,
		-1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y)
	return h + (roundf(h / f.get_height(_px)) - 1.0) * ART.LINE_GAP + 2.0


func _layout() -> void:
	var m: Dictionary = UiAssets.entry(_id)["content_margin"]
	var at := Vector2(float(m["left"]), float(m["top"]))
	var w := width - at.x - float(m["right"])
	var h := text_height(w)
	_label.position = at
	_label.size = Vector2(w, h)
	var foot := next.size.y if _foot else 0.0
	var full := at.y + h + (FOOT_GAP + foot if _foot else 0.0) + float(m["bottom"])
	size = Vector2(width, maxf(MIN_H, ceilf(full)))
	_bg.size = size
	var y := size.y - float(m["bottom"]) - foot
	next.position = Vector2(at.x + w - next.size.x, y).round()


func _process(delta: float) -> void:
	if typing():
		_shown = minf(float(_text.length()), _shown + delta / float(DB.balance.get_value("ui.tutorial_char_s", 0.02)))
		_label.visible_characters = int(_shown) if typing() else -1
	elif _back != "":
		_back_t -= delta
		if _back_t <= 0.0:
			say(_back, true)


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if typing():
		finish()
	elif _back != "":
		say(_back, true)
	elif next.visible:
		next.press()
