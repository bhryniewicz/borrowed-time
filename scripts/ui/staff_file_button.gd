# StaffFileButton – przycisk nadrukowany na druku firmy (okno resetu, mały RESET ze strzałką przy koncie): pole w
# tuszowej ramce ze znacznikami w rogach. Najechanie / fokus – pole zalewa bordowy tusz, wciśnięcie – siada na
# cieniu, nieaktywny – kreski i blady napis. Zachowanie i dźwięki jak PlaqueButton.
class_name StaffFileButton
extends PlaqueButton

const DROP := 4.0
const GLYPH_PX := 2.0
## Zawrócona strzałka (pixel art ×2).
const TURN_BACK: Array[String] = [
	"....##..........",
	"...###..........",
	"..####..........",
	".############...",
	"##############..",
	"##############..",
	".####......####.",
	"..###.......###.",
	"...##.......###.",
	"............###.",
	"...........####.",
	"...###########..",
	"...##########...",
	"...########.....",
]

var glyph: Array[String] = []  # rysunek zamiast napisu


static func create(caption: String, px: Vector2) -> StaffFileButton:
	var b := StaffFileButton.new()
	b.text = caption
	b.custom_minimum_size = px
	b.size = px
	return b


static func create_reset(px: Vector2) -> StaffFileButton:
	var b := create("", px)
	b.glyph = TURN_BACK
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
	var col: Color = Pal.FLESH_DARK if disabled else (Pal.BONE if lit else Pal.VOID)
	if not glyph.is_empty():
		_draw_glyph(r, col)
		return
	var f := _font(&"LabelTitle", LETTER_SPACING)
	var px := 24
	var y := r.position.y + (r.size.y - f.get_ascent(px) - f.get_descent(px)) * 0.5 + f.get_ascent(px)
	draw_string(f, Vector2(r.position.x, y).round(), text.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, px, col)


func _draw_glyph(r: Rect2, col: Color) -> void:
	if glyph == TURN_BACK:
		var tex := UiAssets.texture(&"staff_reset_icon")
		var ts := tex.get_size()
		draw_texture_rect(tex, Rect2((r.get_center() - ts * 0.5).round(), ts), false,
			Color.WHITE if col == Pal.BONE else col.lerp(Color.WHITE, 0.25))
		return
	var at := (r.get_center() - Vector2(glyph[0].length(), glyph.size()) * GLYPH_PX * 0.5).round()
	for y in glyph.size():
		for x in glyph[y].length():
			if glyph[y][x] == "#":
				draw_rect(Rect2(at + Vector2(x, y) * GLYPH_PX, Vector2(GLYPH_PX, GLYPH_PX)), col)
