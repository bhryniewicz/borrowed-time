# MachineSheetDismantle – pozycja ROZBIÓRKA na samym dole druku KARTY MASZYNY (autor 24.12.2026: nie luźny przycisk na
# scenie). Pod kreską działu: nagłówek, zwrot Złomu i ostrzeżenie o osadzonych kryształach, z prawej pole ROZBIERZ.
# Klik w pole pyta na miejscu (TAK / NIE; NIE stoi tam, gdzie było pole, więc podwójny klik niczego nie rozbiera),
# dopiero TAK = `confirmed`. Maszyna nie do rozebrania: szare pole z powodem z logiki.
# Dane (akcja `dismantle` z GameAPI) dostaje gotowe – nic nie liczy.
class_name MachineSheetDismantle
extends Control

signal asked  # pole ROZBIERZ wciśnięte (panel sprawdza świeżą akcję)
signal confirmed

const SIZE := Vector2(474, 74)
const RULE := Rect2(-8, 0, 491, 2)  # jak kreski działów na arkuszu
const HEAD := Rect2(0, 8, 300, 26)
const HEAD_PX := 23
const LINE_1 := Rect2(0, 34, 300, 20)
const LINE_2 := Rect2(0, 53, 300, 20)
const LINE_PX := 17
const FIELD := Rect2(316, 14, 158, 48)
const YES := Rect2(260, 14, 100, 48)
const NO := Rect2(374, 14, 100, 48)
const FIELD_PX := 22
const FIELD_MIN_PX := 14
const RULE_A := 0.55
const OFF_A := 0.30

var asking := false

var _act: Dictionary = {}
var _crystals := 0
var _hot: Control
var _off := false


func _init() -> void:
	name = "Dismantle"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `act` – akcja `dismantle` tej sztuki (pusta: pozycji nie ma), `crystals` – ile kryształów siedzi w Maszynie.
func setup(act: Dictionary, crystals: int) -> void:
	if str([act, crystals]) == str([_act, _crystals]) and get_child_count() > 0:
		return
	_act = act
	_crystals = crystals
	asking = asking and enabled()
	_rebuild()


func enabled() -> bool:
	return bool(_act.get("enabled", false))


## Pytanie TAK / NIE; false – cofa je bez zmian.
func ask(on: bool) -> void:
	asking = on and enabled()
	_rebuild()


func retire() -> void:
	_off = true
	for c in get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


func _rebuild() -> void:
	UiBits.clear(self)
	_hot = null
	visible = not _act.is_empty()
	add_child(LevelPaper.rect(RULE, Color(Pal.SCAB, RULE_A)))
	_label(tr("UI_MPANEL_DISM_ASK" if asking else "UI_MPANEL_DISM_HEAD"), HEAD_PX, true,
		Pal.BLOOD if asking else Pal.INK, HEAD)
	var refund := int((_act.get("preview", {}) as Dictionary).get("refund_scrap", 0))
	_label(tr("UI_MPANEL_DISM_REFUND_FMT").format({"n": refund}), LINE_PX, false, Pal.SCAB_DEEP, LINE_1)
	if _crystals > 0:
		_label(tr("UI_MPANEL_LOST"), LINE_PX, false, Pal.BLOOD, LINE_2).name = "Lost"
	if asking:
		_field("Yes", tr("UI_MPANEL_DISM_YES"), YES, true, confirmed.emit)
		_field("No", tr("UI_MPANEL_DISM_NO"), NO, false, ask.bind(false))
		return
	var why := tr("WHY_%s" % str(_act.get("why_disabled", "busy")).to_upper())
	_field("Field", tr("UI_MPANEL_DISMANTLE") if enabled() else why, FIELD, true, asked.emit)


func _label(s: String, px: int, bold: bool, col: Color, r: Rect2) -> Label:
	var l := LevelPaper.ink(s, px, col, r)
	while px > FIELD_MIN_PX and _width(s, px, bold) > r.size.x:
		px -= 1
	DocFont.apply(l, px, bold)
	l.uppercase = false
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(l)
	return l


static func _width(s: String, px: int, bold := true) -> float:
	return (DocFont.BOLD if bold else DocFont.REGULAR).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


## Pole druku do kliknięcia; `red` – ostrzegawcze (utrata Maszyny), inaczej zwykłe.
func _field(id: String, s: String, r: Rect2, red: bool, act: Callable) -> void:
	var c := Control.new()
	c.name = id
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE if _off else Control.MOUSE_FILTER_STOP
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled() else Control.CURSOR_FORBIDDEN
	c.draw.connect(_draw_field.bind(c, s, red))
	c.mouse_entered.connect(_point.bind(c, true))
	c.mouse_exited.connect(_point.bind(c, false))
	c.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
			return
		accept_event()
		if enabled():
			AudioHub.play("ui_click")
		act.call())
	add_child(c)


func _point(c: Control, on: bool) -> void:
	_hot = c if on else (null if _hot == c else _hot)
	if on and enabled():
		AudioHub.play("ui_hover")
	c.queue_redraw()


## Podwójna ramka jak pole stempla; najechane wypełnia się tuszem.
func _draw_field(c: Control, s: String, red: bool) -> void:
	var r := Rect2(Vector2.ZERO, c.size)
	var ink := Pal.BLOOD if red else Pal.INK
	var text := ink
	if not enabled():
		ink = Pal.FLESH_DARK
		text = Pal.SCAB_DEEP
		c.draw_rect(r, Color(Pal.ASH_LIGHT, OFF_A))
	elif c == _hot:
		c.draw_rect(r, ink)
		text = Pal.BONE
	c.draw_rect(r.grow(-1.5), ink, false, 3.0)
	c.draw_rect(r.grow(-6.5), text if c == _hot and enabled() else ink, false, 1.0)
	var f := DocFont.BOLD
	var px := FIELD_PX
	while px > FIELD_MIN_PX and _width(s, px) > r.size.x - 22.0:
		px -= 1
	c.draw_string(f, Vector2((r.size.x - _width(s, px)) * 0.5,
		(r.size.y + f.get_ascent(px) - f.get_descent(px)) * 0.5 + 2.0).round(), s,
		HORIZONTAL_ALIGNMENT_LEFT, -1, px, text)
