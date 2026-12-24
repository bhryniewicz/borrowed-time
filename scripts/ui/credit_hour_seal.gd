# CreditHourSeal – pole stempla PŁACĘ w prawym dolnym rogu druku „Przedłużenie terminu” (autor 24.12.2026: treść z
# lewej, stempel z prawej). Dopóki nie zaznaczono kary: przygaszona podpowiedź i odmowa. Gotowe: napis i pole lekko
# pulsują, najechanie / fokus – ramka i blady ślad pieczęci. Klik zgłasza `pressed`, stempel spuszcza druk
# (CreditHourForm). `use(id)` – inny odcisk (wynik losowania). „Ogranicz ruch” – bez pulsu.
class_name CreditHourSeal
extends Control

signal pressed

## Odcisk, który zostaje na druku – JEDYNE miejsce wyboru: podbija dział umów, nie firma (autor 24.12.2026).
## Propozycje (art/v3/gen_stamp_signs.py): teczka, spinacz z pieczęcią, podpis z datownikiem; dawny – `undevil_stamp`.
const STAMPS: Array[StringName] = [&"stamp_staff_folder", &"stamp_staff_seal", &"stamp_staff_sign", &"undevil_stamp"]
const STAMP := &"stamp_staff_folder"
const HINT_PX := 40
const HINT_OFF_PX := 23
const PULSE_S := 1.4
const GHOST_A := 0.2
const TILT := -4.0
const PAD := 15.0

static var stamp_id := STAMP  # inna propozycja tylko z sondy (`--seal=`)

var ready_to_stamp := false:
	set(v):
		ready_to_stamp = v
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if v else Control.CURSOR_FORBIDDEN
		_refresh()
var imprint: TextureRect  # odcisk, który zostaje na druku
var _done := false
var _clock := 0.0
var _hover := false
var _hint: Label


func _init(r: Rect2) -> void:
	name = "Seal"
	position = r.position
	size = r.size
	focus_mode = Control.FOCUS_ALL
	_hint = LevelPaper.ink("", HINT_PX, Pal.SCAB, Rect2(Vector2.ZERO, r.size), HORIZONTAL_ALIGNMENT_CENTER)
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_hint)
	use(stamp_id)
	mouse_entered.connect(_point.bind(true))
	mouse_exited.connect(_point.bind(false))
	focus_entered.connect(_refresh)
	focus_exited.connect(_refresh)
	ready_to_stamp = false


## Odcisk, który spadnie na pole – zawsze jeden, nowy zastępuje poprzedni.
func use(id: StringName) -> void:
	if imprint != null:
		imprint.queue_free()
	imprint = LevelPaper.stamp(Rect2(Vector2.ZERO, size).grow(-PAD), TILT, id)
	imprint.visible = false
	add_child(imprint)


## Stempel w drodze: pole puste, bez podpowiedzi. `show_print` – odcisk już na papierze.
func close(show_print := false) -> void:
	_done = true
	_refresh()
	imprint.visible = show_print
	imprint.modulate.a = 1.0


func clear() -> void:
	_done = false
	use(stamp_id)
	_refresh()


func _point(on: bool) -> void:
	_hover = on
	if on and ready_to_stamp and not _done:
		AudioHub.play("ui_hover")
	_refresh()


func _lit() -> bool:
	return not _done and (_hover or has_focus())


func _refresh() -> void:
	_hint.visible = not _done
	_hint.text = tr("UI_CREDIT_WAIVER_PAY" if ready_to_stamp else "UI_CREDIT_PICK_FIRST")
	DocFont.apply(_hint, HINT_PX if ready_to_stamp else HINT_OFF_PX, ready_to_stamp)
	_hint.add_theme_color_override(&"font_color", Pal.SCAB if ready_to_stamp else Pal.FLESH_DARK)
	if not _done:
		imprint.visible = _lit() and ready_to_stamp
		imprint.modulate.a = GHOST_A
	queue_redraw()


func _process(delta: float) -> void:
	_clock += delta
	if ready_to_stamp and not _done and not Settings.reduce_motion:
		queue_redraw()


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if (mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT) or e.is_action_pressed(&"ui_accept"):
		accept_event()
		pressed.emit()


func _draw() -> void:
	if _done:
		return
	if ready_to_stamp:
		var a := 0.16
		if _lit():
			a = 0.24
		elif not Settings.reduce_motion:
			a = lerpf(0.06, 0.20, 0.5 - 0.5 * cos(TAU * _clock / PULSE_S))
		draw_rect(Rect2(Vector2.ZERO, size).grow(-5), Color(Pal.SCAB, a))
	if _lit():
		draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), Pal.SCAB if ready_to_stamp else Pal.FLESH_DARK, false, 2.0)
