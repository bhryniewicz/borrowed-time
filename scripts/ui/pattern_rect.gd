# Wzory pikselowe rysowane w kodzie (STYL §3.4: wzory pikselowo, bez gradientow):
# HATCH – ukosne kreskowanie (zablokowane gniazdo, tlo nakladek), GRID – kratka blueprintu,
# DASHED – przerywana ramka 1 px (puste sloty, „? UNDISCOVERED”),
# HSTRIPES – poziome paski 1 px co `step` (okno Karty Paktu: SCAB/BLOOD, plansza 05). Kolory tylko z Pal.
class_name PatternRect
extends Control

enum Pattern { HATCH, GRID, DASHED, HSTRIPES }

@export var pattern: Pattern = Pattern.HATCH
@export var bg: Color = Pal.VOID_2
@export var fg: Color = Pal.ASH
@export var step: int = 4
@export var fill_bg: bool = true
@export var dash: int = 3


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(p: Pattern, background: Color, foreground: Color, pattern_step: int = 4) -> PatternRect:
	pattern = p
	bg = background
	fg = foreground
	step = maxi(pattern_step, 2)
	queue_redraw()
	return self


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var w := int(size.x)
	var h := int(size.y)
	if fill_bg:
		draw_rect(Rect2(0, 0, w, h), bg)
	match pattern:
		Pattern.HATCH:
			# Ukosne linie 1 px (x + y) % step == 0, rysowane odcinkami poziomymi po 1 px.
			for y in h:
				var x := (step - (y % step)) % step
				while x < w:
					draw_rect(Rect2(x, y, 1, 1), fg)
					x += step
		Pattern.GRID:
			var x := 0
			while x < w:
				draw_rect(Rect2(x, 0, 1, h), fg)
				x += step
			var y := 0
			while y < h:
				draw_rect(Rect2(0, y, w, 1), fg)
				y += step
		Pattern.HSTRIPES:
			var y := 0
			while y < h:
				draw_rect(Rect2(0, y, w, 1), fg)
				y += step
		Pattern.DASHED:
			_dashed_line(Vector2i(0, 0), Vector2i(1, 0), w)
			_dashed_line(Vector2i(0, h - 1), Vector2i(1, 0), w)
			_dashed_line(Vector2i(0, 0), Vector2i(0, 1), h)
			_dashed_line(Vector2i(w - 1, 0), Vector2i(0, 1), h)


func _dashed_line(from: Vector2i, dir: Vector2i, length: int) -> void:
	var i := 0
	while i < length:
		var seg := mini(dash, length - i)
		var p := from + dir * i
		if dir.x != 0:
			draw_rect(Rect2(p.x, p.y, seg, 1), fg)
		else:
			draw_rect(Rect2(p.x, p.y, 1, seg), fg)
		i += dash * 2
