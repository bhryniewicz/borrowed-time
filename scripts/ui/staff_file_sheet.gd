# StaffFileSheet – przewijany druk w AKTACH PRACOWNIKA: wszystkie wpisy na jednym arkuszu, podzielone na działy
# (nagłówek działu `NAZWA n/max` + linia + wiersze StaffFileRow). Kółko, pasek po prawej, `reveal()` / `to_section()`.
# Tylko układ i przewijanie – stany wierszy podaje ekran (scar_tree_screen.gd).
class_name StaffFileSheet
extends Control

signal scrolled  # położenie zmienione (także w trakcie animacji)
signal moved_by_hand  # kółko, pasek, gładzik – nie skok z zakładki

const HEAD_H := 46.0
const SECTION_GAP := 26.0
const BOTTOM_PAD := 24.0
const WHEEL_PX := 150.0
const SCROLL_S := 0.22  # ROBOCZE
const REVEAL_PAD := 4.0
const BAR_W := 10.0
const BLEED := 14.0  # zapas z lewej na znacznik zaznaczenia (okno przycina zawartość)

var rows: Dictionary = {}  # id → StaffFileRow
var _heads: Dictionary = {}  # klucz działu → Label
var _tops: Dictionary = {}  # klucz działu → y nagłówka
var _order: Array[Dictionary] = []  # {key, ids}
var _roll: Control
var _bar: VScrollBar
var _goal := 0.0
var _tw: Tween
var _by_code := false


func _init(view: Vector2, bar_x: float) -> void:
	name = "Page"
	size = view
	mouse_filter = Control.MOUSE_FILTER_PASS
	var clip := Control.new()
	clip.name = "Clip"
	clip.clip_contents = true
	clip.position = Vector2(-BLEED, 0)
	clip.size = view + Vector2(BLEED, 0)
	clip.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(clip)
	_roll = Control.new()
	_roll.name = "Roll"
	_roll.position = Vector2(BLEED, 0)
	_roll.size = view
	_roll.mouse_filter = Control.MOUSE_FILTER_PASS
	clip.add_child(_roll)
	_bar = VScrollBar.new()
	_bar.name = "Bar"
	_bar.custom_minimum_size = Vector2(BAR_W, 0)
	_bar.position = Vector2(bar_x, 0)
	_bar.size = Vector2(BAR_W, view.y)
	_bar.focus_mode = Control.FOCUS_NONE
	for part: Array in [[&"scroll", Pal.BONE_SHADE], [&"grabber", Pal.FLESH_DARK], [&"grabber_highlight", Pal.SCAB],
			[&"grabber_pressed", Pal.SCAB]]:
		var sb := StyleBoxFlat.new()
		sb.anti_aliasing = false
		sb.bg_color = part[1]
		_bar.add_theme_stylebox_override(part[0], sb)
	_bar.value_changed.connect(_on_value)
	add_child(_bar)


func add_section(key: String, title: Label, section_rows: Array[StaffFileRow]) -> void:
	_heads[key] = title
	_roll.add_child(title)
	var line := ColorRect.new()
	line.name = "Line_" + key
	line.color = Pal.SCAB
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_child(line)
	var ids: Array[String] = []
	for r in section_rows:
		_roll.add_child(r)
		rows[r.id] = r
		ids.append(r.id)
	_order.append({"key": key, "ids": ids})


func set_head(key: String, text: String) -> void:
	(_heads[key] as Label).text = text


## Rozstawia działy i wiersze od góry (po każdej zmianie tekstów).
func arrange() -> void:
	var y := 0.0
	for s: Dictionary in _order:
		var h: Label = _heads[s["key"]]
		_tops[s["key"]] = y
		h.position = Vector2(0, y)
		h.size = Vector2(size.x, HEAD_H - 10)
		var line := h.get_child(0) as ColorRect
		line.position = Vector2(0, HEAD_H - 9)
		line.size = Vector2(size.x, 3)
		y += HEAD_H
		for id: String in s["ids"]:
			var r: StaffFileRow = rows[id]
			r.position = Vector2(0, y)
			y += r.fit()
		y += SECTION_GAP
	_roll.size.y = y - SECTION_GAP + BOTTOM_PAD
	_bar.max_value = maxf(_roll.size.y, size.y)
	_bar.page = size.y
	_bar.visible = _roll.size.y > size.y


func order() -> Array[String]:
	var out: Array[String] = []
	for s: Dictionary in _order:
		out.append_array(s["ids"])
	return out


func offset() -> float:
	return _bar.value


## Dział, który czyta gracz: ostatni z nagłówkiem w górnej jednej trzeciej okna; na samym dole – ostatni widoczny.
func section_at() -> String:
	if _order.is_empty():
		return ""
	if _goal >= _max() - 1.0 and _max() > 0.0:
		return str(_order.back()["key"])
	var key := str(_order[0]["key"])
	for s: Dictionary in _order:
		if float(_tops[s["key"]]) <= _goal + size.y / 3.0:
			key = str(s["key"])
	return key


func in_view(id: String) -> bool:
	var r: StaffFileRow = rows[id]
	return r.position.y >= offset() - 1.0 and r.position.y + r.size.y <= offset() + size.y + 1.0


## Choć kawałek wiersza w oknie.
func touches_view(id: String) -> bool:
	var r: StaffFileRow = rows[id]
	return r.position.y + r.size.y > offset() and r.position.y < offset() + size.y


func to_section(key: String, smooth := true) -> void:
	if _tops.has(key):
		_go(float(_tops[key]), smooth)


## Cały wiersz w oknie; pierwszy wiersz działu – razem z nagłówkiem.
func reveal(id: String, smooth := true) -> void:
	var r: StaffFileRow = rows.get(id)
	if r == null:
		return
	var top := r.position.y - REVEAL_PAD
	for s: Dictionary in _order:
		if not (s["ids"] as Array).is_empty() and s["ids"][0] == id:
			top = float(_tops[s["key"]])
	if top < _goal:
		_go(top, smooth)
	elif r.position.y + r.size.y + REVEAL_PAD > _goal + size.y:
		_go(r.position.y + r.size.y + REVEAL_PAD - size.y, smooth)


func scroll_by(px: float) -> void:
	_go(_goal + px, true)
	moved_by_hand.emit()


func _max() -> float:
	return maxf(0.0, _bar.max_value - size.y)


func _go(y: float, smooth: bool) -> void:
	_goal = clampf(roundf(y), 0.0, _max())
	if _tw != null and _tw.is_valid():
		_tw.kill()
	if not smooth or Settings.reduce_motion or not is_inside_tree():
		_set_value(_goal)
		return
	_tw = create_tween()
	_tw.tween_method(_set_value, _bar.value, _goal, SCROLL_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _set_value(v: float) -> void:
	_by_code = true
	_bar.value = v
	_by_code = false


func _on_value(v: float) -> void:
	_roll.position.y = -roundf(v)
	if not _by_code:  # przeciąganie paska
		if _tw != null and _tw.is_valid():
			_tw.kill()
		_goal = v
		moved_by_hand.emit()
	scrolled.emit()


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		accept_event()
		scroll_by(WHEEL_PX * (1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0))
	elif e is InputEventPanGesture:
		accept_event()
		scroll_by((e as InputEventPanGesture).delta.y * WHEEL_PX * 0.2)
