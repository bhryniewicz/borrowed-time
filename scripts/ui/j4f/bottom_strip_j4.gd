# Dolny pas pod polem gry Piwnicy v3 J4 (pakiet J4-F): `ink` 4 px (szczelina pod ramą pola), krawędź `panel` 3 px,
# tło `void-2`. Na ekranie (0, 968) 1532×112. Na pasie: wachlarz Ręki (lewy róg), demon z dymkiem. Tylko rysuje.
class_name J4BottomStrip
extends Control

const GAP := 4
const EDGE := 3


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Pal.VOID_2)
	draw_rect(Rect2(0, 0, size.x, GAP), Pal.INK)
	draw_rect(Rect2(0, GAP, size.x, EDGE), Pal.PANEL)
