# Dymek rozmowy: tekst pisany litera po literze (klik = cały od razu), pod nim POMIŃ SZKOLENIE i DALEJ. Wysokość liczy
# z pełnego tekstu, więc nic nie skacze przy pisaniu. „Ogranicz ruch”: cały tekst od razu.
# `say` – nowa kwestia, `aside` – kwestia na chwilę (potem wraca poprzednia).
extends Control

signal next_pressed
signal skip_pressed

const ART := preload("res://scripts/ui/tutorial/tut_art.gd")
const BUTTON := preload("res://scripts/ui/tutorial/tut_button.gd")
const FOOT_GAP := 12.0
const MIN_H := 160.0

var next: Control
var skip: Control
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


func _init(id := &"tut_bubble", w := 372.0, font_px := 22) -> void:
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
	skip = BUTTON.printed(tr("ACTION_TUTORIAL_SKIP"), 16, true)
	skip.sound = "ui_back"
	skip.pressed.connect(func() -> void: skip_pressed.emit())
	add_child(skip)
	next = BUTTON.printed(tr("UI_TUT_NEXT"), 26 if font_px > 24 else 20)
	next.pressed.connect(func() -> void: next_pressed.emit())
	add_child(next)
	next.visible = false


## Bez przycisków (pożegnanie).
func no_buttons() -> void:
	_foot = false
	skip.visible = false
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
	if on == _next_on and t == next.text:
		return
	_next_on = on
	next.visible = on and _foot
	next.text = t
	next.fit_size()
	_layout()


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
	var foot := maxf(skip.size.y, next.size.y) if _foot else 0.0
	var full := at.y + h + (FOOT_GAP + foot if _foot else 0.0) + float(m["bottom"])
	size = Vector2(width, maxf(MIN_H, ceilf(full)))
	_bg.size = size
	var y := size.y - float(m["bottom"]) - foot
	var room := w - (next.size.x + 12.0 if next.visible else 0.0)
	skip.px = ART.fit(DocFont.REGULAR, skip.text, 16, room)
	skip.fit_size()
	skip.position = Vector2(at.x, y + (foot - skip.size.y) * 0.5).round()
	next.position = Vector2(at.x + w - next.size.x, y + (foot - next.size.y) * 0.5).round()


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
