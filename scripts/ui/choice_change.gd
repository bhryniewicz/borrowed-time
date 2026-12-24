# ChoiceChange – „było → będzie” na druku wyboru (ChoiceSheet), gdy perk już jest i rośnie mu poziom: odcisk
# „ULEPSZENIE · POZIOM 1 → 2” w podwójnej ramce i duży wiersz wartości. Strzałki nie ma w kroju – jest rysowana.
class_name ChoiceChange
extends RefCounted

const MARK_PX := 21
const MARK_DEG := -1.2
const MARK_PAD := 11.0
const MARK_ARROW_GAP := 12.0  # w odcisku luźniej
const MARK_ARROW_K := 1.1
const DELTA_H := 58.0
const DELTA_PX := 46
const DELTA_MIN_PX := 34
const ARROW_GAP := 8.0
const ARROW_K := 0.95  # długość strzałki / rozmiar pisma


static func mark(r: Rect2, level: int, next: int) -> Control:
	var c := _canvas(r, "Upgrade")
	c.pivot_offset = r.size * 0.5
	c.rotation_degrees = MARK_DEG
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	c.draw.connect(_draw_mark.bind(c, level, next))
	return c


## Wiersz wartości na górze `r`, pismo zmniejszane do szerokości.
static func delta(r: Rect2, was: String, will: String) -> Control:
	var c := _canvas(Rect2(r.position, Vector2(r.size.x, DELTA_H)), "Delta")
	var px := DELTA_PX
	while px > DELTA_MIN_PX and text_w(was, px) + _arrow_w(px) + text_w(will, px) > r.size.x:
		px -= 2
	var at := Vector2(0, _baseline(DELTA_H, px) + 1.0)
	c.draw.connect(func() -> void: _draw_change(c, at, was, will, px, Pal.FLESH_DARK))
	return c


static func text_w(s: String, px: int, bold := true) -> float:
	var f: Font = DocFont.BOLD if bold else DocFont.REGULAR
	return ceilf(f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)


static func _canvas(r: Rect2, id: String) -> Control:
	var c := Control.new()
	c.name = id
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func _baseline(h: float, px: int) -> float:
	return roundf((h + DocFont.BOLD.get_ascent(px) - DocFont.BOLD.get_descent(px)) * 0.5)


static func _draw_mark(ci: Control, level: int, next: int) -> void:
	var r := Rect2(Vector2.ZERO, ci.size)
	for line: Array in [[1.5, 3.0], [5.5, 1.0]]:  # wygładzone – ramka stoi lekko krzywo
		var q := r.grow(-float(line[0]))
		var a := q.position
		var b := q.end
		ci.draw_polyline(PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y), a, Vector2(a.x + 2.0, a.y)]),
			Pal.BLOOD, line[1], true)
	var y := _baseline(r.size.y, MARK_PX) + 1.0
	ci.draw_string(DocFont.BOLD, Vector2(MARK_PAD, y), ci.tr("UI_PERK_PICK_UPGRADE").to_upper(),
		HORIZONTAL_ALIGNMENT_LEFT, -1, MARK_PX, Pal.BLOOD)
	var was := ci.tr("UI_PERK_PICK_LEVEL_FMT").format({"n": level}).to_upper()
	var will := str(next)
	var x := r.size.x - MARK_PAD - text_w(was, MARK_PX) - text_w(will, MARK_PX) - _arrow_w(MARK_PX)
	_draw_change(ci, Vector2(x, y), was, will, MARK_PX, Pal.BLOOD)


## Rysuje `was → will` od punktu `at` (linia pisma), `was` kolorem `from`, reszta krwią.
static func _draw_change(ci: Control, at: Vector2, was: String, will: String, px: int, from: Color) -> void:
	var f := DocFont.BOLD
	ci.draw_string(f, at, was, HORIZONTAL_ALIGNMENT_LEFT, -1, px, from)
	var gap := _arrow_gap(px)
	var x := at.x + text_w(was, px) + gap
	var w := _arrow_w(px) - gap * 2.0
	var y := at.y - roundf(px * 0.34)
	var head := roundf(px * 0.26)
	var th := roundf(px * 0.12)
	ci.draw_rect(Rect2(x, y - th * 0.5, w - head, th), Pal.BLOOD)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(x + w - head * 1.3, y - head), Vector2(x + w, y),
		Vector2(x + w - head * 1.3, y + head)]), Pal.BLOOD)
	ci.draw_string(f, Vector2(x + w + gap, at.y), will, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Pal.BLOOD)


static func _arrow_w(px: int) -> float:
	return roundf(px * (MARK_ARROW_K if px == MARK_PX else ARROW_K)) + _arrow_gap(px) * 2.0


static func _arrow_gap(px: int) -> float:
	return MARK_ARROW_GAP if px == MARK_PX else ARROW_GAP
