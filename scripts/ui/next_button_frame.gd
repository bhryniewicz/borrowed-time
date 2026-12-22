# „Dalej”, wariant 3: sama strzałka w prostokątnej ramce tuszowej na skrawku druku (bez napisu – jak ikona).
# Najechanie – pole zalewa się tuszem, strzałka zostaje w kolorze papieru; wciśnięcie – skrawek siada na cieniu.
class_name NextButtonFrame
extends NextButton

const SIZE := Vector2(154, 118)
const PAPER := Vector2(148, 112)


func base_size() -> Vector2:
	return SIZE


func hover_shift() -> float:
	return 0.0


func press_shift() -> float:
	return 4.0


func _draw() -> void:
	draw_rect(Rect2(_begin(), PAPER), Pal.INK)
	_tex("next_frame", Vector2.ONE * roundf(_shift))
