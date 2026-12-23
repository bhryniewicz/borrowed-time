# MenuTextButton – pozycja menu głównego jako sam napis (22.12.2026, wariant 3): krój sztandarów (ScreenBanner) z
# obrysem `ink`, bez tła. Najechana / fokus: napis `bone`, pod nim rozwija się od środka bordowa kreska jak
# maźnięcie farbą (wielokąt ze zwężonymi końcami).
class_name MenuTextButton
extends MenuItemButton

const SIZE := Vector2(460, 72)
const SIZE_BIG := Vector2(460, 104)
const PX := 56
const CAP := 0.63
const SUB_PX := 16
const BAR_H := 7.0
const BAR_OUT := 22.0  # o tyle kreska wystaje za napis
const BAR_Y := 62.0


func item_size(big: bool) -> Vector2:
	return SIZE_BIG if big else SIZE


func _draw() -> void:
	var f := ScreenBanner.title_font()
	var s := ScreenBanner.title_case(text)
	var dy := _dy()
	if _heat > 0.0:
		var half := (f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x * 0.5 + BAR_OUT) * _heat
		var c := Vector2(size.x * 0.5, BAR_Y + dy)
		draw_colored_polygon(brush(c + Vector2(2, 3), half, BAR_H), Pal.INK)
		draw_colored_polygon(brush(c, half, BAR_H), Pal.BLOOD)
	_line(f, PX, CAP, s, Rect2(0, dy - 2.0, size.x, SIZE.y - 14.0), _ink_color(), 10, 3)
	if sub != "":
		_line(_font(&"LabelLabel", 0), SUB_PX, 0.62, sub.to_upper(), Rect2(0, BAR_Y + 12.0 + dy, size.x, SUB_PX),
			Pal.BONE_SHADE, 0, TEXT_SHADOW)


## Maźnięcie farbą o połowie szerokości `half` – wspólne z zakładkami i wierszami Ustawień.
static func brush(c: Vector2, half: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(-half, 1), c + Vector2(-half * 0.8, -h * 0.4),
		c + Vector2(half * 0.7, -h * 0.5), c + Vector2(half, -1), c + Vector2(half * 0.85, h * 0.4),
		c + Vector2(-half * 0.75, h * 0.5)])
