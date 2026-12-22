# StaffFileAccount – kwit Udziałów pod zdjęciem w AKTACH PRACOWNIKA, na całą szerokość kolumny, w stylu druków
# poziomów: wyrwana góra i dół, bordowy pasek `UDZIAŁY 6-U`, ikona i tuż przy niej duża liczba (DocFont), a po
# prawej papierowe pole RESET (StaffFileButton; opis w dymku ekranu). Liczba przelicza się po zmianie, przy braku
# środków mignie `alarm`.
class_name StaffFileAccount
extends Control

const SIZE := Vector2(406, 210)  # widoczny papier: x 3…403 (gen_staff_file.py: ACCOUNT)
const TEXT_X := 30.0
const ICON := 66.0
const LINE_Y := 118.0  # środek ikony i liczby
const NUM_GAP := 10.0
const RESET := Rect2(256, 66, 120, 106)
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
	StaffFileBits.band(self, SIZE.x, tr("UI_FILE_NO_SHARES"), TEXT_X)
	var ic := UiAssets.boxed(&"icon_shares", Vector2(ICON, ICON))
	ic.position = Vector2(TEXT_X, LINE_Y - ICON * 0.5)
	add_child(ic)
	var x := TEXT_X + ICON + NUM_GAP
	_num = StaffFileBits.put(self, StaffFileBits.number(Pal.VOID), Rect2(x, LINE_Y - 33.0, RESET.position.x - x, 76))
	_num.name = "Number"
	reset = StaffFileButton.create(tr("UI_FILE_RESET"), RESET.size, &"staff_reset_icon")
	reset.name = "Reset"
	reset.focus_mode = Control.FOCUS_NONE
	reset.position = RESET.position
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
