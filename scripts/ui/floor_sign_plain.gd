# FloorSignPlain – podpis lokacji, wariant A: sam napis bez podkładu. Mały wiersz „PIĘTRO −2”, odstęp, duża nazwa
# krojem dokumentów; czytelność daje ciemny obrys i twardy cień. Wsuwa się z góry i przenika, znika przenikaniem.
class_name FloorSignPlain
extends FloorSignLook

const W := 1200.0
const LINE_PX := 36
const NAME_PX := 100
const NAME_MIN_PX := 60
const GAP := 50.0  # między „PIĘTRO −N” a nazwą
const SLIDE := 70.0
const OUTLINE := {LINE_PX: 12, NAME_PX: 20}
const SHADOW_Y := {LINE_PX: 3, NAME_PX: 7}

var _box: Control


func setup(no: String, title: String) -> void:
	_box = Control.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	var y := _line(tr("UI_FLOOR_NO_FMT").format({"n": no}), LINE_PX, LINE_PX, Pal.FLESH, 0.0)
	y = _line(title, NAME_PX, NAME_MIN_PX, Pal.BONE, y + GAP)
	size = Vector2(W, y)


## Wiersz od `y`, liczony po wersalikach (bez zapasu nad i pod literami); zwraca jego dół.
func _line(s: String, px: int, min_px: int, col: Color, y: float) -> float:
	var fs := fit_px(DocFont.REGULAR, s.to_upper(), px, min_px, W)
	var l := ChoiceFullscreen.head_label(s, fs, col)
	l.add_theme_color_override(&"font_outline_color", Pal.VOID_DEEP)
	l.add_theme_constant_override(&"outline_size", int(OUTLINE[px]))
	l.add_theme_color_override(&"font_shadow_color", Pal.INK)
	l.add_theme_constant_override(&"shadow_outline_size", int(OUTLINE[px]))
	l.add_theme_constant_override(&"shadow_offset_y", int(SHADOW_Y[px]))
	_box.add_child(l)
	var cap := roundf(fs * 0.68)
	l.position = Vector2(0, roundf(y + cap - DocFont.REGULAR.get_ascent(fs)))
	l.size = Vector2(W, DocFont.REGULAR.get_height(fs))
	return y + cap


func pose(into: float, out: float) -> void:
	_box.position.y = roundf(-SLIDE * (1.0 - ease_out(into)))
	modulate.a = into * (1.0 - out)


func top() -> float:
	return 44.0
