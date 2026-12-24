# ShareTrackAxis – oś przewijania na dole druku „kurs udziałów”: cienka linia przez cały tor, kropka na progu, który
# coś odblokowuje (pełna – już mamy, pusta – przed nami), kreska na pozostałych poziomach i prosta ramka na
# odcinku, który widać. Klik i przeciąganie przewija papier (`scrubbed` 0…1 – miejsce na torze).
class_name ShareTrackAxis
extends Control

signal scrubbed(u: float)

const H := 56.0
const PAD := 14.0  # pół ramki poza końcami linii
const LINE_W := 2.0
const DONE_W := 4.0
const DOT := 6.0
const TICK := 5.0
const HEAD := 8.0  # kropka bieżącego kursu
const THUMB_H := 34.0
const THUMB_W := 3.0

var _miles: Array[float] = []
var _bare: Array[float] = []
var _ink := 0.0
var _view := Vector2(0, 1)
var _drag := false


## Ułamki toru: progi z rzeczami i poziomy bez niczego.
func setup(miles: Array[float], bare: Array[float]) -> void:
	name = "Axis"
	size.y = H
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_miles = miles
	_bare = bare
	resized.connect(queue_redraw)


## `ink` – dokąd doszedł kurs, `view` – widoczny odcinek (ułamki toru).
func show_state(ink: float, view: Vector2) -> void:
	if is_equal_approx(ink, _ink) and view.is_equal_approx(_view):
		return
	_ink = ink
	_view = view
	queue_redraw()


func _x(u: float) -> float:
	return PAD + clampf(u, 0.0, 1.0) * (size.x - PAD * 2.0)


func _draw() -> void:
	var y := H * 0.5
	var now := _x(_ink)
	draw_line(Vector2(PAD, y), Vector2(size.x - PAD, y), Pal.FLESH_DARK, LINE_W)
	draw_line(Vector2(PAD, y), Vector2(now, y), Pal.BLOOD, DONE_W)
	for u in _bare:
		draw_line(Vector2(_x(u), y - TICK), Vector2(_x(u), y + TICK), Pal.BLOOD if u <= _ink else Pal.FLESH_DARK, LINE_W)
	for u in _miles:
		var p := Vector2(_x(u), y)
		if u <= _ink + 0.0005:
			draw_circle(p, DOT, Pal.BLOOD, true, -1.0, true)
		else:
			draw_circle(p, DOT, Pal.BONE, true, -1.0, true)
			draw_circle(p, DOT, Pal.FLESH_DARK, false, LINE_W, true)
	draw_circle(Vector2(now, y), HEAD, Pal.VOID, true, -1.0, true)
	draw_circle(Vector2(now, y), HEAD - 3.0, Pal.ALARM, true, -1.0, true)
	var x0 := _x(_view.x)
	draw_rect(Rect2(x0, y - THUMB_H * 0.5, _x(_view.y) - x0, THUMB_H), Pal.VOID, false, THUMB_W)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_drag = (e as InputEventMouseButton).pressed
		if _drag:
			_scrub((e as InputEventMouseButton).position.x)
		accept_event()
	elif e is InputEventMouseMotion and _drag:
		_scrub((e as InputEventMouseMotion).position.x)
		accept_event()


func _scrub(x: float) -> void:
	scrubbed.emit(clampf((x - PAD) / (size.x - PAD * 2.0), 0.0, 1.0))
