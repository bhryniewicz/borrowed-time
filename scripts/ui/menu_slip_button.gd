# MenuSlipButton – pozycja menu głównego jako kwitek z bloczka UNDEVIL INC. (22.12.2026, wariant 4): papier druków
# firmy z odcinkiem i pieczęcią (`menu_slip_*`, art/menu/gen_menu_buttons.py), napis maszynowy (DocFont) tuszem.
# W spoczynku papier przygaszony; najechany / fokus – pełne światło i wysunięty w prawo; wciśnięty – w dół;
# nieaktywny – ciemny, napis wygaszony.
class_name MenuSlipButton
extends MenuItemButton

const SIZE := Vector2(440, 66)
const SIZE_BIG := Vector2(440, 100)
const SLIPS := 4
const STUB := 62.0  # odcinek z pieczęcią – napis obok
const PULL := 14.0  # wysunięcie najechanego kwitka
const DROP := Vector2(5, 5)
const DIM_IDLE := 0.24
const DIM_PRESSED := 0.34
const DIM_DISABLED := 0.62
const PX := 32
const CAP := 0.66
const SUB_PX := 18


func _init() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func item_size(big: bool) -> Vector2:
	return SIZE_BIG if big else SIZE


func _draw() -> void:
	var big := sub != ""
	var r := Rect2(Vector2(0.0 if Settings.reduce_motion else roundf(PULL * _heat), _dy()), item_size(big))
	var id := &"menu_slip_large" if big else StringName("menu_slip_%d" % (index % SLIPS + 1))
	var tex := UiAssets.texture(id, Vector2i(r.size))
	draw_texture_rect(tex, Rect2(r.position + DROP, r.size), false, Color(Pal.INK, 0.8))
	var dim := DIM_DISABLED if disabled else (DIM_PRESSED if _sunk() else lerpf(DIM_IDLE, 0.0, _heat))
	draw_texture_rect(tex, r, false, Color.WHITE.lerp(Pal.VOID, dim))
	var area := Rect2(r.position + Vector2(STUB, 0), Vector2(r.size.x - STUB, r.size.y - 8.0))
	if big:
		area.size.y -= SUB_PX + 10.0
	var col := Pal.VOID if not disabled else Pal.VOID_2
	_line(DocFont.BOLD, PX, CAP, text, area, col.lerp(Pal.SCAB, _heat))
	if big:
		_line(DocFont.REGULAR, SUB_PX, CAP, sub, Rect2(area.position.x, area.end.y - 4.0, area.size.x, SUB_PX), Pal.PANEL)
