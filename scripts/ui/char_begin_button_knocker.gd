# Przycisk startu, wariant 1: żelazna kołatka – rogaty łeb z pierścieniem w paszczy na dębowej desce, napis na okuciu
# z grotem lilii. Najechanie – oczy się żarzą, pierścień się unosi; wciśnięcie – pierścień uderza w deskę.
class_name CharBeginButtonKnocker
extends CharBeginButton

const SIZE := Vector2(458, 236)
const BOARD := Rect2(0, 28, 452, 164)  # deska bez łba i pierścienia (cień)
const RING_AT := Vector2(32, 112)
const CAPTION := Rect2(192, 76, 196, 68)


func base_size() -> Vector2:
	return SIZE


func hover_shift() -> float:
	return -10.0


func press_shift() -> float:
	return 8.0


func _draw() -> void:
	draw_rect(Rect2(BOARD.position + Vector2(SHADOW, SHADOW), BOARD.size), Pal.INK)
	_tex(_state_id("begin_knocker"), Vector2.ZERO)
	_tex(_state_id("begin_ring"), RING_AT + Vector2(0, roundf(_shift)))
	_title(CAPTION)
