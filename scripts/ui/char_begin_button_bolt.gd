# Przycisk startu, wariant 3: rygiel wrót – napis wybity na sztabie w dwóch skoblach. Najechanie – sztaba jaśnieje
# i drgnie w prawo; wciśnięcie – odsuwa się i odsłania żar zza wrót.
class_name CharBeginButtonBolt
extends CharBeginButton

const SIZE := Vector2(458, 174)
const DOOR := Vector2(452, 160)
const SLOT_END := 448.0  # tu sztaba znika w okuciu
const BAR_AT := Vector2(12, 46)
const STAPLES: Array[Vector2] = [Vector2(66, 34), Vector2(346, 34)]
const CAPTION := Rect2(108, 0, 214, 68)  # względem sztaby


func base_size() -> Vector2:
	return SIZE


func hover_shift() -> float:
	return 4.0


func press_shift() -> float:
	return 34.0


func _draw() -> void:
	draw_rect(Rect2(Vector2(SHADOW, SHADOW), DOOR), Pal.INK)
	_tex(_state_id("begin_door"), Vector2.ZERO)
	var o := BAR_AT + Vector2(roundf(_shift), 0)
	var tex := UiAssets.texture(_state_id("begin_bar"))
	var sz := Vector2(minf(tex.get_width(), SLOT_END - o.x), tex.get_height())
	draw_texture_rect_region(tex, Rect2(o, sz), Rect2(Vector2.ZERO, sz))
	_title(Rect2(o + CAPTION.position, CAPTION.size))
	for at in STAPLES:
		_tex(_state_id("begin_staple"), at)
