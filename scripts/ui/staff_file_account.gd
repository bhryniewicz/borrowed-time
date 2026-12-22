# StaffFileAccount – kwit konta pod zdjęciem w AKTACH PRACOWNIKA: ikona i duża liczba Udziałów (jak czas na raporcie
# podsumowania), pod nimi przycisk RESET. Liczba przelicza się po zmianie, przy braku środków mignie `alarm`.
class_name StaffFileAccount
extends Control

const SIZE := Vector2(400, 262)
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
	StaffFileBits.put(self, StaffFileBits.silk(tr("HUD_SCARS"), 16, Pal.BONE), Rect2(60, 23, 300, 24))
	var ic := UiAssets.boxed(&"icon_shares", Vector2(66, 66))
	ic.position = Vector2(64, 74)
	add_child(ic)
	_num = StaffFileBits.put(self, StaffFileBits.number(Pal.VOID), Rect2(148, 68, 236, 76))
	_num.name = "Number"
	reset = StaffFileButton.create(tr("UI_FILE_RESET"), Vector2(312, 60))
	reset.name = "Reset"
	reset.focus_mode = Control.FOCUS_NONE
	reset.position = Vector2(60, 158)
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
