# PaperChoice – pole wyboru na druku: napis i pod nim (niekoniecznie) zasada jednym wierszem. Ramka pełna albo
# przerywana. Klik / Enter → `pressed`, a gdy nie wolno (`enabled` = false) – odmowa. Nic nie liczy.
# Używają: WSZYSTKO ALBO NIC na druku Działu Umów (CreditHourGamble) i na raporcie (SummaryGambleDrum).
class_name PaperChoice
extends Control

signal pressed

const RULE_MIN_PX := 16  # za długa zasada schodzi po 1 px, aż wejdzie w pole
const PAD := 14.0
const OFF_A := 0.45
const LINE := 4.0
const DASH := 9.0

var enabled := true:
	set(v):
		enabled = v
		_refresh()
var word: Label
var rule: Label
var _dashed := false
var _rule_px := 22
var _done := false
var _hover := false


## `word_box` / `rule_box` – wiersze w polu (y, wysokość); szerokość bierze się z pola.
func _init(r: Rect2, word_box: Rect2, word_px: int, rule_box := Rect2(), rule_px := 22, dashed := false) -> void:
	position = r.position
	size = r.size
	_dashed = dashed
	_rule_px = rule_px
	focus_mode = Control.FOCUS_ALL
	word = _line(word_box, Pal.SCAB if dashed else Pal.INK)
	DocFont.apply(word, word_px, true)
	rule = _line(rule_box, Pal.SCAB)
	mouse_entered.connect(_point.bind(true))
	mouse_exited.connect(_point.bind(false))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	_refresh()


func _line(r: Rect2, col: Color) -> Label:
	var l := LevelPaper.ink("", _rule_px, col, Rect2(PAD, r.position.y, size.x - PAD * 2.0, r.size.y),
		HORIZONTAL_ALIGNMENT_CENTER)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(l)
	return l


func say(text: String) -> void:
	rule.text = text
	var px := _rule_px
	var room := size.x - PAD * 2.0  # nie szerokość etykiety – ta rośnie z tekstem
	while px > RULE_MIN_PX and DocFont.apply(rule, px, true).get_string_size(text.to_upper(),
			HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	DocFont.apply(rule, px, true)
	rule.size.x = room
	rule.position.x = PAD


## Napis w dwóch wierszach: łamie na spacji najbliżej środka.
static func two_lines(text: String) -> String:
	var best := -1
	for i in text.length():
		if text[i] == " " and (best < 0 or absi(2 * i + 1 - text.length()) < absi(2 * best + 1 - text.length())):
			best = i
	return text if best < 0 else text.substr(0, best) + "\n" + text.substr(best + 1)


func available() -> bool:
	return enabled and not _done


## Decyzja zapadła: `chosen` – to pole, inaczej gaśnie.
func close(chosen: bool) -> void:
	_done = true
	modulate.a = 1.0 if chosen else OFF_A
	_refresh()


func reopen() -> void:
	_done = false
	modulate.a = 1.0
	_refresh()


func press() -> void:
	if available():
		pressed.emit()
	elif not _done:
		LevelPaper.jolt(self)


func _refresh() -> void:
	if rule == null:
		return
	word.modulate.a = 1.0 if enabled else OFF_A
	rule.add_theme_color_override(&"font_color", Pal.SCAB if enabled else Pal.FLESH_DARK)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if available() else Control.CURSOR_FORBIDDEN
	queue_redraw()


func _point(on: bool) -> void:
	_hover = on
	if on and available():
		AudioHub.play("ui_hover")
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if (mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT) or e.is_action_pressed(&"ui_accept"):
		accept_event()
		press()


func _draw() -> void:
	var lit := not _done and (_hover or has_focus())
	if enabled and lit:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Pal.SCAB, 0.24))
	var box := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	if not _dashed:
		draw_rect(box, Pal.VOID if enabled else Color(Pal.FLESH_DARK, 0.7), false, LINE)
		return
	var p: Array[Vector2] = [box.position, Vector2(box.end.x, box.position.y), box.end,
		Vector2(box.position.x, box.end.y)]
	for i in 4:
		draw_dashed_line(p[i], p[(i + 1) % 4], Pal.SCAB, LINE if lit else LINE * 0.5, DASH)
