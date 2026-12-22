# Przycisk startu, wariant 2: szyld cechowy – kuta tablica z klepsydrą na dwóch łańcuchach pod wysięgnikiem.
# Najechanie – tablica jaśnieje i podjeżdża, obwódka `blood`; wciśnięcie – łańcuchy puszczają o 8 px w dół.
class_name CharBeginButtonSign
extends CharBeginButton

const SIZE := Vector2(458, 232)
const PLATE_AT := Vector2(0, 14)
const CAPTION := Rect2(44, 88, 364, 84)
const SHADOW_BOX := Rect2(26, 76, 398, 112)


func base_size() -> Vector2:
	return SIZE


func press_shift() -> float:
	return 8.0


func _draw() -> void:
	var o := PLATE_AT + Vector2(0, roundf(_shift))
	draw_rect(Rect2(o + SHADOW_BOX.position + Vector2(SHADOW, SHADOW), SHADOW_BOX.size), Pal.INK)
	_tex(_state_id("begin_sign"), o)
	_tex(&"begin_sign_bar", Vector2.ZERO)
	_title(Rect2(o + CAPTION.position, CAPTION.size))
