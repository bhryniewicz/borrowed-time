# SettingsRow – wiersz Ustawień jako tekst (23.12.2026): po lewej nazwa krojem menu głównego (Grenze Gotisch), po
# prawej kontrolka w Silkscreen PL, wszystko bez tła. Wskazany wiersz (kursor albo fokus klawiatury / pada) – nazwa
# `bone` i bordowa kreska jak w menu głównym (MenuItemButton / MenuTextButton).
#   TOGGLE – dwa słowa WŁ. / WYŁ. (`values` = [włączone, wyłączone]); wybrane ma bordowy pikselowy romb,
#   CHOICE – ‹ wartość › (w kółko),
#   SLIDER – cienka linia z podziałką co `STEP` i romb na wartości, obok procent; przeciąganie albo ← / →.
# ← / → zmienia wartość, Enter / A i klik – przełącza albo bierze następną. Wiersz tylko zgłasza wybór (`picked`);
# zapis robi ekran.
class_name SettingsRow
extends MenuItemButton

signal picked(value: Variant)

enum Kind { TOGGLE, CHOICE, SLIDER }

const W := 1060.0
const H := 76.0
const PX := 44
const LABEL_X := 24.0
const BAR_Y := 62.0
const MID_Y := 34.0
const ZONE_X := 560.0  # kontrolka: od tej kolumny do prawej krawędzi
const VALUE_PX := 24
const NOTE_PX := 16
const TRACK_W := 340.0
const TRACK_PAD := 12.0
const STEP := 0.1
const ARROW_HIT := 72.0  # pole kliknięcia strzałki
const DIAMOND := 5  # połowa rombu w „pikselach” po UNIT px
const UNIT := 3.0

var kind := Kind.TOGGLE
var key := &""
var values: Array = [true, false]
var labels: PackedStringArray = []
var value: Variant = null
## Podpowiedź pod listą, gdy wiersz jest wskazany.
var hint := ""
## Dopisek pod wartością nieaktywnego wiersza (dlaczego nie działa).
var note := ""

var _drag := false
var _click_x := -1.0  # klik myszą: miejsce; klawiatura / pad: -1


static func of(p_kind: Kind, p_key: StringName, caption: String) -> SettingsRow:
	var r := SettingsRow.new()
	r.kind = p_kind
	r.key = p_key
	r.name = "Row_%s" % p_key
	r.text = caption
	return r


func _ready() -> void:
	super()
	pressed.connect(_activate)


func item_size(_big: bool) -> Vector2:
	return Vector2(W, H)


func show_value(v: Variant) -> void:
	value = v
	queue_redraw()


## Wskazany kursorem albo fokusem.
func pointed() -> bool:
	return _hovered()


func set_locked(on: bool) -> void:
	disabled = on
	focus_mode = Control.FOCUS_NONE if on else Control.FOCUS_ALL


## Miejsce wartości suwaka na linii (px wiersza).
func track_x(v: float) -> float:
	return ZONE_X + TRACK_PAD + clampf(v, 0.0, 1.0) * TRACK_W


func _hovered() -> bool:
	return _drag or super()


func _gui_input(event: InputEvent) -> void:
	if disabled:
		return
	for dir: int in [-1, 1]:
		if event.is_action_pressed(&"ui_left" if dir < 0 else &"ui_right", true):
			accept_event()
			_step(dir)
			return
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		_click_x = mb.position.x
		if kind == Kind.SLIDER:
			accept_event()
			_slide(mb)
	elif event is InputEventMouseMotion and _drag:
		_slide_to((event as InputEventMouseMotion).position.x)
	elif event.is_action(&"ui_accept"):
		_click_x = -1.0
		if kind == Kind.SLIDER:
			accept_event()


func _slide(mb: InputEventMouseButton) -> void:
	if mb.pressed and mb.position.x >= ZONE_X - TRACK_PAD:
		_drag = true
		grab_focus()
		_slide_to(mb.position.x)
	elif not mb.pressed and _drag:
		_drag = false
		AudioHub.play("ui_click")


func _slide_to(x: float) -> void:
	_pick(clampf(snappedf((x - ZONE_X - TRACK_PAD) / TRACK_W, STEP), 0.0, 1.0))


## ← / →: suwak o krok, przełącznik na lewe / prawe słowo, lista – poprzednia / następna.
func _step(dir: int) -> void:
	var old: Variant = value
	match kind:
		Kind.SLIDER:
			_pick(clampf(snappedf(float(value) + dir * STEP, STEP), 0.0, 1.0))
		Kind.TOGGLE:
			_pick(values[0 if dir < 0 else 1])
		_:
			_pick(values[posmod(_index() + dir, values.size())])
	if value != old:
		AudioHub.play("ui_click")


func _activate() -> void:
	match kind:
		Kind.TOGGLE:
			var side := -1 if _click_x < ZONE_X else (0 if _click_x < (ZONE_X + W) * 0.5 else 1)
			_pick(values[side if side >= 0 else 1 - _index()])
		Kind.CHOICE:
			var back := _click_x >= ZONE_X - TRACK_PAD and _click_x < ZONE_X + ARROW_HIT
			_pick(values[posmod(_index() + (-1 if back else 1), values.size())])


func _pick(v: Variant) -> void:
	if str(v) == str(value):
		return
	show_value(v)
	picked.emit(v)


func _index() -> int:
	for i in values.size():
		if str(values[i]) == str(value):
			return i
	return 0


# --- rysunek ---

func _draw() -> void:
	var f := ScreenBanner.title_font()
	var s := ScreenBanner.title_case(text)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x
	if _heat > 0.0:
		var half := (w * 0.5 + LABEL_X) * _heat
		var c := Vector2(LABEL_X + w * 0.5, BAR_Y)
		draw_colored_polygon(MenuTextButton.brush(c + Vector2(2, 3), half, MenuTextButton.BAR_H), Pal.INK)
		draw_colored_polygon(MenuTextButton.brush(c, half, MenuTextButton.BAR_H), Pal.BLOOD)
	_line(f, PX, MenuTextButton.CAP, s, Rect2(LABEL_X, 0, w, MID_Y * 2.0), _ink_color(), 10, 3)
	match kind:
		Kind.TOGGLE:
			_draw_toggle()
		Kind.CHOICE:
			_draw_choice()
		_:
			_draw_slider()


func _draw_toggle() -> void:
	var half := (W - ZONE_X) * 0.5
	for i in 2:
		var on := _index() == i
		var x := ZONE_X + half * i
		if on:
			_diamond(Vector2(x + TRACK_PAD, MID_Y), Pal.BLOOD)
		_value(labels[i], Rect2(x + 40.0, 0, 0, MID_Y * 2.0), _ink_color() if on else Pal.FLESH_DARK, -1)


func _draw_choice() -> void:
	var col := _ink_color()
	for side: float in [-1.0, 1.0]:
		var x := ZONE_X + TRACK_PAD if side < 0.0 else W - TRACK_PAD
		_chevron(Vector2(x, MID_Y), side, Pal.FLESH.lerp(Pal.BONE, _heat) if not disabled else col)
	_value(labels[_index()], Rect2(ZONE_X, 0, W - ZONE_X, MID_Y * 2.0), col, 0)
	if disabled and note != "":
		_line(silk(), NOTE_PX, 0.62, note.to_upper(), Rect2(ZONE_X, MID_Y + 18.0, W - ZONE_X, NOTE_PX), Pal.FLESH_DARK,
			0, TEXT_SHADOW)


func _draw_slider() -> void:
	var y := MID_Y
	var x0 := track_x(0.0)
	var at := roundf(track_x(float(value)))
	draw_rect(Rect2(x0 - 1, y - 2, TRACK_W + 2, 5), Pal.VOID)
	draw_rect(Rect2(x0, y - 1, TRACK_W, 3), Pal.ASH_LIGHT)
	for i in roundi(1.0 / STEP) + 1:
		var x := roundf(track_x(i * STEP))
		var tick := Rect2(x - 1, y - 7, 3, 15)
		draw_rect(tick.grow(1), Pal.VOID)
		draw_rect(tick, Pal.FLESH if x <= at else Pal.ASH_LIGHT)
	draw_rect(Rect2(x0, y - 1, at - x0, 3), Pal.FLESH.lerp(Pal.BONE, _heat))
	_diamond(Vector2(at, y), Pal.BLOOD, true)
	_value("%d%%" % roundi(float(value) * 100.0), Rect2(ZONE_X, 0, W - ZONE_X - TRACK_PAD, y * 2.0), _ink_color(), 1)


## Napis kontrolki: `align` -1 do lewej, 0 na środku, 1 do prawej.
func _value(s: String, r: Rect2, col: Color, align: int) -> void:
	var w := silk().get_string_size(s.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, VALUE_PX).x
	var x := r.position.x if align < 0 else (r.end.x - w if align > 0 else r.position.x + (r.size.x - w) * 0.5)
	_line(silk(), VALUE_PX, 0.62, s.to_upper(), Rect2(x, r.position.y, w, r.size.y), col, 0, TEXT_SHADOW)


## Romb ze schodków UNIT px z obrysem `void`; `big` – znacznik suwaka.
func _diamond(c: Vector2, col: Color, big := false) -> void:
	var n := DIAMOND if big else DIAMOND - 2
	var at := (c - Vector2.ONE * UNIT * 0.5).round()
	for grow: float in [UNIT, 0.0]:
		for i in range(-n, n + 1):
			var k := n - absi(i)
			var r := Rect2(at + Vector2(-k, i) * UNIT, Vector2(k * 2 + 1, 1) * UNIT)
			draw_rect(r.grow(grow), Pal.VOID if grow > 0.0 else col)


## Strzałka ‹ / › ze schodków UNIT px.
func _chevron(c: Vector2, side: float, col: Color) -> void:
	var at := (c - Vector2.ONE * UNIT * 0.5).round()
	for grow: float in [UNIT, 0.0]:
		for i in range(-3, 4):
			var r := Rect2(at + Vector2(side * (2 - absi(i)), i) * UNIT, Vector2(2, 1) * UNIT)
			draw_rect(r.grow(grow), Pal.VOID if grow > 0.0 else col)


static func silk() -> Font:
	return preload("res://assets/fonts/BTSilkscreenPL.ttf")
