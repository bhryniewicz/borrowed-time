# SlimStoneButton – kamień menu (MenuStoneButton) z wąskim marginesem napisu: przyciski pod przegrodami Alembiku
# (240 px) i WRÓĆ obok nich. Margines ramek tabliczki (nine_slice) kamienia nie dotyczy – liczy się ścięty róg.
class_name SlimStoneButton
extends MenuStoneButton

const PAD := 10.0


static func make_slim(caption: String, size_px: Vector2, style: StringName = &"LabelPlaque") -> SlimStoneButton:
	var b := SlimStoneButton.new()
	b.text = caption
	b.text_style = style
	b.custom_minimum_size = size_px
	return b


func needed_width() -> float:
	return ceilf(_text_width() + (CHAMFER + PAD) * 2.0 + SHADOW)
