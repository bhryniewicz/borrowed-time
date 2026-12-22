# StaffFileAccount – świadectwo Udziałów pod zdjęciem w AKTACH PRACOWNIKA, na całą szerokość kolumny: podpis, ikona
# i tuż przy niej duża liczba (DocFont), a na prawym końcu papieru leży kamień resetu (StaffFileStone; opis w dymku
# ekranu). Liczba przelicza się po zmianie, przy braku środków mignie `alarm`.
class_name StaffFileAccount
extends Control

const SIZE := Vector2(406, 152)  # widoczny papier: x 3…403, y 3…143 (gen_staff_file.py: ACCOUNT)
const TEXT_X := 30.0
const ICON := 66.0
const LINE_Y := 94.0  # środek ikony i liczby
const NUM_GAP := 10.0
const STONE_AT := Vector2(263, 24)
const BLINK_STEP := 0.12
const COUNT_S := 0.35  # ROBOCZE

var reset: StaffFileStone
var _num: Label
var _value := -1
var _tw: Tween
var _blink: Tween


func _init() -> void:
	name = "Scars"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(StaffFileBits.paper(&"staff_file_account", SIZE))
	StaffFileBits.put(self, StaffFileBits.typed(tr("HUD_SCARS").to_upper(), 24, Pal.SCAB, true),
		Rect2(TEXT_X + 2.0, 27, 220, 28))
	var ic := UiAssets.boxed(&"icon_shares", Vector2(ICON, ICON))
	ic.position = Vector2(TEXT_X, LINE_Y - ICON * 0.5)
	add_child(ic)
	var x := TEXT_X + ICON + NUM_GAP
	_num = StaffFileBits.put(self, StaffFileBits.number(Pal.VOID), Rect2(x, LINE_Y - 33.0, STONE_AT.x - x, 76))
	_num.name = "Number"
	reset = StaffFileStone.new()
	reset.focus_mode = Control.FOCUS_NONE
	reset.position = STONE_AT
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
