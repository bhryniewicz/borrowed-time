# BackroomRoomSign (system designu: kategoria Zaplecze, komponent `BackroomRoomSign`; pakiet E3, D178): tabliczka
# pomieszczenia na panoramie krypty – dwa łańcuszki nad tabliczką, nazwa 16 `bone` (rozstrzelona, WIELKIE LITERY),
# linia stanu 16 (`flesh`, zamknięte `flesh-dark` z kłódką), opcjonalny znacznik po prawej (`DECIDE`) i nad rogiem
# (`! SPECIAL`). Wybrana – pierścień `blood`. Tylko rysuje; stan podaje ekran (nic nie liczy).
class_name BackroomRoomSign
extends Control

signal pressed

const CHAIN_H := 12

var _box: J4Box
var _name: Label
var _line_row: HBoxContainer
var _tag: J4Box
var _corner: J4Box
var _selected := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_box = J4Box.make([[Pal.INK, 3], [Pal.PANEL, 2]], Pal.VOID_2, 0, Vector4(14, 6, 14, 6))
	_box.position = Vector2(0, CHAIN_H)
	var row := UiBits.hbox(12)
	var col := UiBits.vbox(2)
	_name = J4Bits.label("", &"LabelLabel", Pal.BONE)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_name)
	_line_row = UiBits.hbox(6)
	_line_row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_line_row)
	row.add_child(col)
	_tag = J4Box.make([[Pal.INK, 2]], Pal.BLOOD, 0, Vector4(8, 2, 8, 2))
	_tag.size_flags_vertical = Control.SIZE_SHRINK_END
	_tag.add_child(J4Bits.label("", &"LabelLabel", Pal.BONE))
	_tag.visible = false
	row.add_child(_tag)
	_box.add_child(row)
	add_child(_box)
	_corner = J4Box.make([[Pal.INK, 2]], Pal.BLOOD, 0, Vector4(8, 1, 8, 1))
	_corner.add_child(J4Bits.label("", &"LabelLabel", Pal.BONE))
	_corner.visible = false
	add_child(_corner)
	_box.resized.connect(_fit)
	gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed \
				and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			pressed.emit())


## Nazwa, linia stanu (Label albo wiersz z ikonami), znacznik po prawej i nad rogiem ("" – brak).
func set_state(name_text: String, line: Control, tag := "", corner := "") -> void:
	_name.text = name_text
	UiBits.clear(_line_row)
	if line != null:
		_line_row.add_child(line)
	(_tag.get_child(0) as Label).text = tag
	_tag.visible = tag != ""
	(_corner.get_child(0) as Label).text = corner
	_corner.visible = corner != ""
	_box.reset_size()
	_fit()


func set_selected(on: bool) -> void:
	if on == _selected:
		return
	_selected = on
	_box.rings = [[Pal.INK, 3], [Pal.BLOOD if on else Pal.PANEL, 3 if on else 2]]
	_box.restyle()


## Rozmiar węzła = tabliczka + łańcuszki; środek X tabliczki = środek węzła (ekran ustawia position.x = cx - w/2).
func _fit() -> void:
	custom_minimum_size = Vector2(_box.size.x, _box.size.y + CHAIN_H)
	size = custom_minimum_size
	_corner.reset_size()
	_corner.position = Vector2(_box.size.x + 6, CHAIN_H - _corner.size.y + 2)
	queue_redraw()


func _draw() -> void:
	for x: float in [_box.size.x * 0.25, _box.size.x * 0.75]:
		draw_rect(Rect2(roundf(x) - 1, 0, 3, CHAIN_H), Pal.INK)
		draw_rect(Rect2(roundf(x), 0, 1, CHAIN_H), Pal.ASH_LIGHT)
