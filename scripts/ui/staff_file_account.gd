# StaffFileAccount – kwit konta pod zdjęciem w AKTACH PRACOWNIKA: ikona i duża liczba Udziałów (jak czas na raporcie
# podsumowania) i tuż obok mały RESET (strzałka; opis w dymku ekranu) – jedna linijka. Liczba przelicza się po
# zmianie, przy braku środków mignie `alarm`.
class_name StaffFileAccount
extends Control

const SIZE := Vector2(406, 150)  # widoczny papier: x 3…403, y 12…140
const LINE_Y := 95.0  # środek linijki
const RESET := 60.0
const BLINK_STEP := 0.12
const COUNT_S := 0.35  # ROBOCZE

var reset: StaffFileButton
var _num: Label
var _value := -1
var _tw: Tween
var _blink: Tween


func _init() -> void:
	name = "Scars"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(StaffFileBits.paper(&"staff_file_account", SIZE))
	StaffFileBits.put(self, StaffFileBits.silk(tr("HUD_SCARS"), 16, Pal.BONE), Rect2(60, 23, 316, 24))
	var ic := UiAssets.boxed(&"icon_shares", Vector2(66, 66))
	ic.position = Vector2(60, LINE_Y - 33.0)
	add_child(ic)
	_num = StaffFileBits.put(self, StaffFileBits.number(Pal.VOID), Rect2(134, LINE_Y - 38.0, 178, 76),
		HORIZONTAL_ALIGNMENT_RIGHT)
	_num.name = "Number"
	reset = StaffFileButton.create_reset(Vector2(RESET, RESET))
	reset.name = "Reset"
	reset.focus_mode = Control.FOCUS_NONE
	reset.position = Vector2(384.0 - RESET + StaffFileButton.DROP, LINE_Y - RESET * 0.5)
	add_child(reset)


func show_value(v: int, animate: bool) -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	var from := _value
	_value = v
	if animate and from >= 0 and from != v and not Settings.reduce_motion:
		_tw = create_tween()
		_tw.tween_method(func(x: float) -> void: _num.text = str(roundi(x)), float(from), float(v), COUNT_S)
	else:
		_num.text = str(v)


func blink() -> void:
	if _blink != null and _blink.is_valid():
		_blink.kill()
	_blink = create_tween()
	for k in 2:
		for c: Color in [Pal.ALARM, Pal.VOID]:
			_blink.tween_callback(_num.add_theme_color_override.bind(&"font_color", c))
			_blink.tween_interval(BLINK_STEP)
