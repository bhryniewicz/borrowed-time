# WERSJA 1 (23.12.2026) – poprzedni koncept, zostaje do porównania na prośbę autora; nowy: share_track_axis.gd.
# ShareTrackTapeV1 – minimapa: cały wykres na taśmie dalekopisu. Krew – osiągnięte, ołówek – prognoza, kreski – kamienie
# milowe, ramka – to, co widać na ekranie. Klik i przeciąganie przewija arkusze (`scrubbed` 0…1).
class_name ShareTrackTapeV1
extends Control

signal scrubbed(u: float)

const SIZE := Vector2(1640, 104)
const FIELD := Rect2(20, 20, 1600, 64)
const SHADOW := Vector2(6, 8)
const SHADOW_A := 0.6

var _line := PackedVector2Array()
var _miles: Array[float] = []
var _ink := 0.0
var _view := Vector2(0, 1)
var _drag := false


func setup(line: PackedVector2Array, miles: Array[float]) -> void:
	name = "Tape"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_line = line
	_miles = miles


## `ink` – dokąd doszedł kurs, `view` – widoczny odcinek (ułamki wykresu).
func show_state(ink: float, view: Vector2) -> void:
	if is_equal_approx(ink, _ink) and view.is_equal_approx(_view):
		return
	_ink = ink
	_view = view
	queue_redraw()


func _at(p: Vector2) -> Vector2:
	return FIELD.position + p * FIELD.size


func _draw() -> void:
	var tex := UiAssets.texture(&"share_tape", Vector2i(SIZE))
	draw_texture_rect(tex, Rect2(SHADOW, SIZE), false, Color(Pal.INK, SHADOW_A))
	draw_texture_rect(tex, Rect2(Vector2.ZERO, SIZE), false)
	var x0 := _at(Vector2(clampf(_view.x, 0.0, 1.0), 0)).x
	var x1 := _at(Vector2(clampf(_view.y, 0.0, 1.0), 0)).x
	var box := Rect2(x0, 14, x1 - x0, SIZE.y - 28)
	draw_rect(box, Color(Pal.BLOOD, 0.14))
	for u in _miles:
		var done := u <= _ink + 0.0005
		draw_rect(Rect2(roundf(_at(Vector2(u, 0)).x) - 1.0, 76, 3, 10), Pal.BLOOD if done else Pal.FLESH)
	var past := PackedVector2Array()
	var ahead := PackedVector2Array()
	for p in _line:
		(past if p.x <= _ink else ahead).append(_at(p))
	if not past.is_empty() and not ahead.is_empty():
		ahead.insert(0, past[-1])
	if ahead.size() > 1:
		draw_polyline(ahead, Pal.FLESH, 2.0, true)
	if past.size() > 1:
		draw_polyline(past, Pal.BLOOD, 4.0, true)
	if not past.is_empty():
		draw_circle(past[-1], 8.0, Pal.VOID, true, -1.0, true)
		draw_circle(past[-1], 5.0, Pal.ALARM, true, -1.0, true)
	draw_rect(box, Pal.VOID, false, 4.0)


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
	scrubbed.emit(clampf((x - FIELD.position.x) / FIELD.size.x, 0.0, 1.0))
