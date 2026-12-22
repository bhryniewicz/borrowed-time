# „Dalej”, wariant 2: emaliowana tabliczka-drogowskaz jak w urzędzie, cała w kształcie strzałki. Najechanie – emalia
# się rozjaśnia i tabliczka rusza w prawo; wciśnięcie – jeszcze dalej.
class_name NextButtonSign
extends NextButton

const SIZE := Vector2(412, 120)
const CAPTION := Rect2(44, 6, 260, 100)
const PLATE := Vector2(392, 112)
const TIP := 64.0  # długość grotu


func base_size() -> Vector2:
	return SIZE


func _draw() -> void:
	var o := Vector2(roundf(_shift), 0)
	var s := o + _begin()
	var x := s.x + PLATE.x - TIP
	draw_colored_polygon(PackedVector2Array([s, Vector2(x, s.y), Vector2(s.x + PLATE.x, s.y + PLATE.y * 0.5),
		Vector2(x, s.y + PLATE.y), Vector2(s.x, s.y + PLATE.y)]), Pal.INK)
	_tex("next_sign", o)
	_print(text, Rect2(o + CAPTION.position, CAPTION.size), FONT_SIZE, Pal.BONE if _lit() else Pal.BONE_SHADE, true)
