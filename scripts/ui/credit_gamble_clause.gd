# CreditGambleClause – ramka „KLAUZULA LOSOWA §7” na druku N-1 (propozycja 23.12.2026, domyślnie wyłączona). Dwa układy:
# &"refuse" – jedna kratka GRAM O UMORZENIE zamiast warunku (porażka = odmowa, nic się nie płaci);
# &"double" – po wyborze warunku PŁACĘ albo GRAM (porażka = kara podwójna). Szansa liczbą i dziesięcioma polami bębna.
class_name CreditGambleClause
extends Control

signal chosen(gamble: bool)

const SIZE := Vector2(814, 104)
const CAPTION := Rect2(12, 5, 600, 28)
const NOTE := Rect2(12, 74, 610, 28)
const ODDS := Rect2(640, 12, 162, 62)
const TEXT_PX := 23
const NAME_PX := 32
const ODDS_PX := 56
const PIP := Vector2(12, 12)
const PIP_STEP := 16.0

var mode: StringName
var locked := false
var pay: Option
var gamble: Option
var _note: Label


func _init(p_mode: StringName) -> void:
	mode = p_mode
	name = "Clause"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink(tr("UI_CREDIT_GAMBLE_CLAUSE"), TEXT_PX, Pal.SCAB, CAPTION, true)
	var x := 10.0
	if mode == &"double":
		pay = _option("UI_CREDIT_GAMBLE_PAY", x, 190.0, false)
		x += 196.0
	gamble = _option("UI_CREDIT_GAMBLE_PLAY", x, 622.0 - x, true)
	_note = _ink("", TEXT_PX, Pal.SCAB_DEEP, NOTE, false)
	_note.uppercase = false
	set_stake("")
	var odds := _ink("%d%%" % CreditGambleDater.chance_pct(), ODDS_PX, Pal.INK, ODDS, true)
	odds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func options() -> Array[Option]:
	var out: Array[Option] = []
	if pay != null:
		out.append(pay)
	out.append(gamble)
	return out


## Skutki pod kratkami; `stake` – podwójna kara wybranego warunku (np. „500 KRWI”).
func set_stake(stake: String) -> void:
	if mode == &"refuse":
		_note.text = tr("UI_CREDIT_GAMBLE_NOTE_REFUSE")
	elif stake == "":
		_note.text = tr("UI_CREDIT_GAMBLE_NOTE_DOUBLE")
	else:
		_note.text = tr("UI_CREDIT_GAMBLE_NOTE_STAKE").format({"stake": stake})


func mark(is_gamble: bool, any := true) -> void:
	gamble.on = any and is_gamble
	if pay != null:
		pay.on = any and not is_gamble


func _option(key: String, x: float, w: float, is_gamble: bool) -> Option:
	var o := Option.new(tr(key), w)
	o.position = Vector2(x, 32)
	o.pressed.connect(func() -> void:
		if not locked:
			chosen.emit(is_gamble))
	add_child(o)
	return o


func _ink(s: String, px: int, col: Color, r: Rect2, bold: bool) -> Label:
	var l := LevelPaper.ink(s, px, col, r)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	DocFont.apply(l, px, bold)
	add_child(l)
	return l


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(Pal.SCAB, 0.09))
	draw_rect(Rect2(1, 1, SIZE.x - 2, SIZE.y - 2), Pal.SCAB, false, 2.0)
	draw_line(Vector2(628, 8), Vector2(628, SIZE.y - 8), Color(Pal.SCAB, 0.7), 2.0)
	var n := CreditGambleDater.FACES
	var at := Vector2(ODDS.get_center().x - (n * PIP_STEP - 4.0) * 0.5, 76).round()
	for i in n:
		var r := Rect2(at + Vector2(i * PIP_STEP, 0), PIP)
		if i < CreditGambleDater.WIN_FACES.size():
			draw_rect(r, Pal.VOID)
		else:
			draw_rect(r.grow(-1), Color(Pal.SCAB, 0.6), false, 2.0)


## Kratka z napisem – jak warunek druku, ale w jednej linii.
class Option:
	extends Control

	signal pressed

	const BOX := Rect2(6, 5, 32, 32)

	var on := false:
		set(v):
			on = v
			queue_redraw()
	var _hover := false

	func _init(label: String, w: float) -> void:
		size = Vector2(w, 42)
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var l := LevelPaper.ink(label, NAME_PX, Pal.INK, Rect2(50, 2, w - 50, 42))
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		DocFont.apply(l, NAME_PX)
		add_child(l)
		mouse_entered.connect(_set_hover.bind(true))
		mouse_exited.connect(_set_hover.bind(false))
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _set_hover(v: bool) -> void:
		_hover = v
		if v:
			AudioHub.play("ui_hover")
		queue_redraw()

	func _gui_input(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if (mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT) or e.is_action_pressed(&"ui_accept"):
			accept_event()
			pressed.emit()

	func _draw() -> void:
		var lit := _hover or has_focus()
		if on or lit:
			draw_rect(Rect2(Vector2.ZERO, size), Color(Pal.SCAB, 0.20 if on else 0.10))
		if lit:
			draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), Pal.SCAB, false, 2.0)
		draw_rect(BOX, Pal.VOID, false, 4.0)
		if on:
			var r := BOX.grow(-8)
			draw_line(r.position, r.end, Pal.BLOOD, 6.0)
			draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), Pal.BLOOD, 6.0)
