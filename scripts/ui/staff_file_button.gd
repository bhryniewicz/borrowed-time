# StaffFileButton – przycisk nadrukowany na druku firmy (RESET, okno resetu): pole w tuszowej ramce ze znacznikami w
# rogach. Najechanie / fokus – pole zalewa bordowy tusz, wciśnięcie – siada na cieniu, nieaktywny – kreski i blady
# napis. Zachowanie i dźwięki jak PlaqueButton.
class_name StaffFileButton
extends PlaqueButton

const DROP := 4.0


static func create(caption: String, px: Vector2) -> StaffFileButton:
	var b := StaffFileButton.new()
	b.text = caption
	b.custom_minimum_size = px
	b.size = px
	return b


func _fit() -> void:
	_fitted_text = text


func needed_width() -> float:
	return custom_minimum_size.x


func _draw() -> void:
	var lit := _hovered() or _sunk()
	var r := Rect2(Vector2.ZERO, size - Vector2(DROP, DROP))
	var ink: Color = Pal.FLESH if disabled else Pal.SCAB
	if disabled:
		var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for k in 4:
			draw_dashed_line(c[k], c[(k + 1) % 4], ink, 2.0, 8.0)
	else:
		draw_rect(Rect2(r.position + Vector2(DROP, DROP), r.size), Pal.FLESH_DARK)
		if _sunk() and not Settings.reduce_motion:
			r.position += Vector2(DROP, DROP) * 0.5
		draw_rect(r, ink)
		draw_rect(r.grow(-2), Pal.SCAB if lit else Pal.BONE)
		draw_rect(r.grow(-7), Pal.BONE_SHADE if lit else ink, false, 2.0)
	var f := _font(&"LabelTitle", LETTER_SPACING)
	var px := 24
	var y := r.position.y + (r.size.y - f.get_ascent(px) - f.get_descent(px)) * 0.5 + f.get_ascent(px)
	draw_string(f, Vector2(r.position.x, y).round(), text.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, px,
		Pal.FLESH_DARK if disabled else (Pal.BONE if lit else Pal.VOID))
