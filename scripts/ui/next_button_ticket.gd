# „Dalej”, wariant 1: odcinek druku Undevil Inc. z perforacją. Najechanie – odcinek odchyla się od grzbietu (szpara
# w perforacji); wciśnięcie – odrywa się.
class_name NextButtonTicket
extends NextButton

const SIZE := Vector2(396, 114)
const STUB_W := 68.0
const PAPER := Vector2(304, 104)
const FIRM := Rect2(20, 10, 260, 24)
const CAPTION := Rect2(20, 44, 200, 48)
const DROP := 0.3  # opadanie odcinka: część przesunięcia w bok


func base_size() -> Vector2:
	return SIZE


func press_shift() -> float:
	return 18.0


func _draw() -> void:
	var o := Vector2(STUB_W + roundf(_shift), roundf(_shift * DROP) if _sunk() else 0.0)
	var sh := _begin()
	draw_rect(Rect2(sh, Vector2(STUB_W, PAPER.y)), Pal.INK)
	draw_rect(Rect2(o + sh, PAPER), Pal.INK)
	_tex("next_stub", Vector2.ZERO, false)
	_tex("next_slip", o)
	_print(tr("UI_FORM_COMPANY"), Rect2(o + FIRM.position, FIRM.size), FIRM_SIZE, Pal.BONE)
	_print(text, Rect2(o + CAPTION.position, CAPTION.size), FONT_SIZE, Pal.BLOOD if _lit() else Pal.VOID_DEEP)
