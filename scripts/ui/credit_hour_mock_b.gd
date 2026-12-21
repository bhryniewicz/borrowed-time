# Makieta B „dział kadr”: urzędnik przy biurku, z prawej druk FORM 60-H – wniosek o nadgodziny. Kwota stała, gracz
# zaznacza JEDEN z trzech planów spłaty; oś czasu pod planami pokazuje, kiedy ile odejdzie. ZŁÓŻ WNIOSEK → pieczątka.
class_name CreditHourMockB
extends CreditHourMockBase

const FORM := Rect2(1030, 112, 820, 944)
const PAD := 62.0
const ROW_Y := 372.0
const ROW_H := 88.0
const PLANS := ["ONE", "PARTS", "BLOOD"]
const STAMP := Vector2(256, 256)

var plan := 0
var _sheet: Control
var _rows: Array[Dictionary] = []
var _axis: _Axis
var _submit: PlaqueButton
var _stamp: TextureRect
var _office: Label


func art_id() -> StringName:
	return &"credit_mock_bg_b"


func title_key() -> String:
	return "UI_CREDITMOCK_B_TITLE"


func _w() -> float:
	return FORM.size.x - PAD * 2.0


func build() -> void:
	var t := CreditHourMockTerms.args()
	var shade := art(&"credit_mock_form", FORM.size, FORM.position + Vector2(14, 16), ui)
	shade.self_modulate = Color(Pal.INK, 0.6)
	_sheet = Control.new()
	_sheet.position = FORM.position
	_sheet.size = FORM.size
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_sheet)
	art(&"credit_mock_form", FORM.size, Vector2.ZERO, _sheet)
	put(silk(tr("UI_CREDITMOCK_B_HEAD"), 16, Pal.VOID), Rect2(PAD, 46, _w(), 24), _sheet)
	put(silk(tr("UI_CREDITMOCK_B_NAME"), 32, Pal.VOID), Rect2(PAD, 74, _w(), 44), _sheet)
	rule(Vector2(PAD, 126), _w(), Pal.SCAB, _sheet, 4)
	var chars := CharBits.characters(GameAPI.snapshot())
	var who: Dictionary = chars[CharBits.find(chars, str(Run.character))] if not chars.is_empty() else {}
	_field(142, "UI_CREDITMOCK_B_WHO", tr(str(who.get("name_key", ""))))
	_field(182, "UI_CREDITMOCK_B_WHY", tr("UI_CREDITMOCK_B_REASON"))
	put(silk(tr("UI_CREDITMOCK_B_HOURS"), 16, Pal.VOID), Rect2(PAD, 236, 300, 72), _sheet)
	put(silk("+" + str(t["now"]), 64, Pal.VOID), Rect2(PAD + 300, 230, 260, 76), _sheet)
	var ic := UiAssets.boxed(&"ui_hourglass_small", Vector2(48, 56))
	_sheet.add_child(ic)
	ic.position = Vector2(FORM.size.x - PAD - 60, 238)
	rule(Vector2(PAD, 318), _w(), Pal.FLESH, _sheet)
	put(silk(tr("UI_CREDITMOCK_B_PICK"), 16, Pal.SCAB), Rect2(PAD, 330, _w(), 28), _sheet)
	for i in PLANS.size():
		_row(i, t)
	_axis = _Axis.new()
	_axis.position = Vector2(PAD, ROW_Y + ROW_H * 3 + 16)
	_axis.size = Vector2(_w(), 128)
	_axis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_axis)
	rule(Vector2(PAD, 794), _w(), Pal.FLESH, _sheet)
	_office = put(silk(tr("UI_CREDITMOCK_B_OFFICE"), 16, Pal.VOID), Rect2(PAD + 400, 802, 296, 28), _sheet,
		HORIZONTAL_ALIGNMENT_RIGHT)
	_stamp = art(&"undevil_stamp", STAMP, Vector2(FORM.size.x - PAD - STAMP.x, 746), _sheet)
	_stamp.rotation_degrees = -8.0
	_stamp.hide()
	_submit = plaque(tr("UI_CREDITMOCK_B_BTN"), Vector2(360, 75), FORM.position + Vector2(PAD, 838), true)
	_submit.pressed.connect(func() -> void: take(plan))


func _field(y: float, key: String, value: String) -> void:
	put(silk(tr(key), 16, Pal.VOID), Rect2(PAD, y, 300, 32), _sheet)
	put(UiBits.label(value, &"LabelBody", Pal.VOID), Rect2(PAD + 300, y, _w() - 300, 32), _sheet)
	rule(Vector2(PAD + 300, y + 33), _w() - 300, Pal.FLESH, _sheet)


func _row(i: int, t: Dictionary) -> void:
	var r := Rect2(FORM.position + Vector2(PAD - 14, ROW_Y + ROW_H * i), Vector2(_w() + 28, ROW_H - 6))
	var h := hot(r)
	var lit := rule(Vector2.ZERO, r.size.x, Pal.BONE, h, r.size.y)
	var box := _Tick.new()
	box.position = Vector2(14, 22)
	box.size = Vector2(36, 36)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(box)
	var key := "UI_CREDITMOCK_B_" + str(PLANS[i])
	put(silk(tr(key), 24, Pal.VOID), Rect2(68, 10, 380, 32), h)
	put(UiBits.label(tr(key + "_DESC").format(t), &"LabelBody", Pal.VOID), Rect2(68, 42, 380, 32), h)
	var sum := str(t["blood"]) if i == 2 else (("−" + str(t["pay"])) if i == 0
		else "%d × −%s" % [int(t["parts"]), str(t["part"])])
	var l := put(silk(sum, 32, Pal.SCAB), Rect2(380, 0, r.size.x - 394, r.size.y), h, HORIZONTAL_ALIGNMENT_RIGHT)
	if i == 2:
		var ic := UiAssets.boxed(&"icon_blood", Vector2(30, 34))
		h.add_child(ic)
		ic.position = Vector2(l.position.x + l.size.x - l.get_minimum_size().x - 42, (r.size.y - 34) * 0.5)
	_rows.append({"lit": lit, "tick": box})


## Klik w wiersz tylko zaznacza plan; bierze dopiero ZŁÓŻ WNIOSEK.
func pick(i: int) -> void:
	if taken.is_empty():
		plan = i
		sync()


func sync() -> void:
	for i in _rows.size():
		(_rows[i]["lit"] as ColorRect).color.a = 0.8 if hover == i else (0.4 if plan == i else 0.0)
		(_rows[i]["tick"] as _Tick).on = plan == i
	var show_plan := hover if hover >= 0 and taken.is_empty() else plan
	var marks: Array = []
	var step := CreditHourMockTerms.after_s()
	match show_plan:
		0:
			marks = [[step, "−" + CreditHourMockTerms.mmss(CreditHourMockTerms.pay_s())]]
		1:
			for k in CreditHourMockTerms.PARTS:
				marks.append([step * (k + 1), "−" + CreditHourMockTerms.mmss(CreditHourMockTerms.part_s())])
		2:
			marks = [[step, "−%d" % CreditHourMockTerms.pay_blood()]]
	_axis.show_marks(marks, step * CreditHourMockTerms.PARTS, "+" + CreditHourMockTerms.mmss(CreditHourMockTerms.give_s()))
	_submit.disabled = not taken.is_empty()
	_submit.text = tr("UI_CREDITMOCK_B_BTN" if taken.is_empty() else "UI_CREDITMOCK_APPROVED")


func on_taken(_i: int) -> void:
	_office.hide()
	slam(_stamp)


## Kratka druku: obrys, zaznaczenie krzyżykiem.
class _Tick:
	extends Control
	var on := false:
		set(v):
			on = v
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Pal.VOID, false, 4.0)
		if on:
			draw_line(Vector2(8, 8), size - Vector2(8, 8), Pal.SCAB, 6.0)
			draw_line(Vector2(size.x - 8, 8), Vector2(8, size.y - 8), Pal.SCAB, 6.0)


## Oś czasu spłaty: w zerze pożyczony piasek, dalej kolejne potrącenia z godziną.
class _Axis:
	extends Control
	const LINE_Y := 62.0
	const X0 := 56.0
	var _marks: Array = []
	var _span := 1.0
	var _give := ""

	func show_marks(marks: Array, span_s: float, give: String) -> void:
		_marks = marks
		_span = span_s
		_give = give
		queue_redraw()

	func _draw() -> void:
		var w := size.x - X0 * 2.0
		draw_rect(Rect2(X0, LINE_Y - 2, w, 4), Pal.VOID)
		for k in int(_span / 60.0) + 1:
			draw_rect(Rect2(X0 + w * k * 60.0 / _span - 1, LINE_Y - 8, 3, 16), Pal.VOID)
		_mark(X0, _give, tr("UI_CREDITMOCK_RIGHT_NOW"), Pal.VOID)
		for m: Array in _marks:
			_mark(X0 + w * float(m[0]) / _span, str(m[1]), CreditHourMockTerms.mmss(float(m[0])), Pal.SCAB)

	func _mark(x: float, top: String, under: String, col: Color) -> void:
		draw_rect(Rect2(x - 9, LINE_Y - 9, 18, 18), col)
		var f := get_theme_font(&"font", &"LabelPlaque")
		draw_string(f, Vector2(x - 80, LINE_Y - 22), top, HORIZONTAL_ALIGNMENT_CENTER, 160, 24, col)
		draw_string(f, Vector2(x - 80, LINE_Y + 36), under.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 160, 16, Pal.VOID)
