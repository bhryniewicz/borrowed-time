# Druk na przystanku trasy, który w całości jest przyciskiem (Paser, Dar): pasek firmy z kodem, treść (dokłada klasa
# pochodna na `_body`) i pole stempla na dole. Najechanie / fokus: kartka unosi się i jaśnieje. Nie wolno (`disabled`)
# – kartka szara. Po decyzji `close`: stempel albo wygaszenie. Bez dymków. `field` pusty – kartka nie jest przyciskiem
# (decyzję zbierają pola ze znakami, które dokłada klasa pochodna).
extends Button

const Bits := preload("res://scripts/ui/encounter/encounter_bits.gd")
const StampField := preload("res://scripts/ui/paper_stamp_field.gd")
const PAPER := &"form_worker_card"
const STAMP_GROW := 10.0  # odcisk wychodzi trochę poza ramkę
const LIFT := 6.0
const REST_DIM := 0.1
const OFF_DIM := 0.42

var _body: Control
var _field: Rect2
var _taken := false  # wybrany druk: zostaje jasny, także gdy kursor zjedzie
var _plain := false  # kartka bez pola stempla: nie przycisk


func _init(r: Rect2, code: String, field: Rect2, off := false) -> void:
	position = r.position
	size = r.size
	_plain = not field.has_area()
	disabled = off or _plain
	_field = field
	flat = true
	for s: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus", &"hover_pressed"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	mouse_default_cursor_shape = CURSOR_ARROW if disabled else CURSOR_POINTING_HAND
	focus_mode = FOCUS_NONE if disabled else FOCUS_ALL
	_body = Bits.paper(PAPER, Rect2(Vector2.ZERO, r.size), true)
	add_child(_body)
	Bits.head(_body, code)
	if _plain:
		mouse_filter = MOUSE_FILTER_IGNORE
		return
	var box := StampField.new(field, Rect2(), Bits.HEAD_PX, Rect2(), Bits.HEAD_PX, true)
	box.name = "StampField"
	box.focus_mode = FOCUS_NONE
	box.mouse_filter = MOUSE_FILTER_IGNORE
	_body.add_child(box)
	for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		s.connect(_light)
	mouse_entered.connect(func() -> void:
		if not disabled:
			AudioHub.play("ui_hover"))
	_light()


func _light() -> void:
	var on := not disabled and (is_hovered() or has_focus())
	_body.position.y = -LIFT if on else 0.0
	_body.modulate = LevelPaper.shade(0.0 if on or _taken else (OFF_DIM if disabled else REST_DIM))


## Decyzja zapadła: na wzięty druk spada stempel, niewzięty gaśnie; żadnego nie można już kliknąć.
func close(taken: bool, still: bool) -> void:
	disabled = true
	_taken = taken
	focus_mode = FOCUS_NONE
	mouse_default_cursor_shape = CURSOR_ARROW
	_light()
	if taken:
		Bits.stamp(_body, &"undevil_stamp", _field.grow(STAMP_GROW), still)
