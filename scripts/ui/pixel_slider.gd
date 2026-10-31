# M9: suwak glosnosci w pikselach – 10 segmentow 8×8 (odstep 2 px), wypelnione BONE-SHADE, puste VOID-2
# z ramka ASH; hover/fokus: ramka BONE. Klik/przeciagniecie ustawia wartosc, strzalki/kolko o 1 segment.
# Bez gradientow i AA; wartosc 0..1 w krokach 0,1. Kolor wypelnienia celowo nie SAND (piasek = czas).
class_name PixelSlider
extends Control

signal value_changed(value: float)

const SEGMENTS := 10
const SEG := 8
const GAP := 2

var value: float = 1.0:
	set(v):
		var nv := clampf(snappedf(v, 1.0 / SEGMENTS), 0.0, 1.0)
		if is_equal_approx(nv, value):
			return
		value = nv
		queue_redraw()
var _hover: bool = false
var _drag: bool = false


func _init() -> void:
	custom_minimum_size = Vector2(SEGMENTS * (SEG + GAP) - GAP, SEG)
	size = custom_minimum_size
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func() -> void:
		_hover = true
		FlowUi.sfx(&"ui_hover")
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hover = false
		queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func set_value_no_signal(v: float) -> void:
	value = v


func _set_from_user(v: float) -> void:
	var before := value
	value = v
	if not is_equal_approx(before, value):
		FlowUi.sfx(&"ui_click")
		value_changed.emit(value)


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed:
		match mb.button_index:
			MOUSE_BUTTON_LEFT:
				_drag = true
				_set_from_user(_value_at(mb.position.x))
				accept_event()
			MOUSE_BUTTON_WHEEL_UP:
				_set_from_user(value + 1.0 / SEGMENTS)
				accept_event()
			MOUSE_BUTTON_WHEEL_DOWN:
				_set_from_user(value - 1.0 / SEGMENTS)
				accept_event()
	elif mb != null and not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		_drag = false
	var mm := event as InputEventMouseMotion
	if mm != null and _drag:
		_set_from_user(_value_at(mm.position.x))
		accept_event()
	if event.is_action_pressed(&"ui_left"):
		_set_from_user(value - 1.0 / SEGMENTS)
		accept_event()
	elif event.is_action_pressed(&"ui_right"):
		_set_from_user(value + 1.0 / SEGMENTS)
		accept_event()


## Klik w segment n (0..9) = (n+1)/10; klik w lewa polowe pierwszego segmentu = 0 (wyciszenie).
func _value_at(x: float) -> float:
	if x < SEG / 2.0:
		return 0.0
	var n := clampi(floori(x / (SEG + GAP)), 0, SEGMENTS - 1)
	return float(n + 1) / SEGMENTS


func _draw() -> void:
	var filled := roundi(value * SEGMENTS)
	var border := Pal.BONE if (_hover or has_focus()) else Pal.ASH
	for i in SEGMENTS:
		var x := i * (SEG + GAP)
		var on := i < filled
		draw_rect(Rect2(x, 0, SEG, SEG), border if not on else Pal.VOID)
		draw_rect(Rect2(x + 1, 1, SEG - 2, SEG - 2), Pal.BONE_SHADE if on else Pal.VOID_2)
