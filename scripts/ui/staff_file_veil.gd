# StaffFileVeil – zasłona utajnionej pozycji w AKTACH PRACOWNIKA. Trzy warianty „tajemnicy” (autor 22.12.2026):
#   1 tusz    – nazwa i opis zamazane pisakiem, `[UTAJNIONE]`; odsłonięcie = tusz ściera się od lewej,
#   2 zszycie – wpis pod zaszytą, zalakowaną zakładką kartki; odsłonięcie = zakładka podwija się w górę,
#   3 kariera – szczebel we mgle, z bladym cieniem pieczątki; odsłonięcie = mgła rzednie.
# Tylko wygląd: cenę i warunek wiersz pokazuje zawsze. `gone` 0 – zasłonięte, 1 – odsłonięte.
class_name StaffFileVeil
extends Control

const INK := 1
const FLAP := 2
const LADDER := 3
const CELL := 4.0  # ziarno pisaka / mgły (px)
const FEATHER := 120.0  # szerokość ścieranej krawędzi
const SEAL_C := Vector2(40, 54)

static var style := INK

var gone := 0.0:
	set(v):
		gone = v
		visible = v < 1.0
		queue_redraw()
var lines: Array[Rect2] = []  # napisy pod tuszem (nazwa, linie opisu)
var _seed := 0
var _text_x := 0.0
var _text_w := 0.0
var _tw: Tween


func _init(perk: String, text_x: float, text_w: float) -> void:
	name = "Veil"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seed = absi(hash(perk))
	_text_x = text_x
	_text_w = text_w


func cover() -> void:
	_kill()
	gone = 0.0
	modulate.a = 1.0


func open(delay: float, time: float) -> void:
	_kill()
	_tw = create_tween()
	_tw.tween_interval(maxf(delay, 0.001))
	_tw.tween_property(self, "gone", 1.0, time)


func clear() -> void:
	_kill()
	gone = 1.0


func moving() -> bool:
	return _tw != null and _tw.is_running()


func _kill() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()


## Powtarzalny szum 0..1 (bez RNG gry).
func _h(a: int, b: int) -> float:
	return float(absi(hash(Vector3i(a, b, _seed))) % 1000) / 1000.0


func _draw() -> void:
	match style:
		FLAP:
			_flap()
		LADDER:
			_mist()
		_:
			_ink()


func _mark(text: String, at: Vector2, px: int, col: Color, w := -1.0) -> void:
	var f := get_theme_font(&"font", &"LabelPlaque")
	draw_string(f, (at + Vector2(0, f.get_ascent(px))).round(), text.to_upper(),
		HORIZONTAL_ALIGNMENT_LEFT if w < 0.0 else HORIZONTAL_ALIGNMENT_CENTER, w, px, col)


# --- 1: zamazane tuszem ---

func _ink() -> void:
	if lines.is_empty():
		return
	if gone <= 0.0:
		_mark("?", Vector2(0, 28), 48, Pal.FLESH_DARK, 80.0)
		_mark(tr("UI_FILE_HIDDEN"), Vector2(lines[0].end.x + 28.0, lines[0].position.y + 3.0), 16, Pal.SCAB)
	for i in lines.size():
		_scribble(lines[i].position, lines[i].size.x + 14.0, lines[i].size.y, i)


## Pociągnięcia pisaka: trzy nachodzące pasma o falującej krawędzi i różnych końcach; ścieranie od lewej ziarnami.
func _scribble(at: Vector2, w: float, h: float, line: int) -> void:
	var front := (w + FEATHER) * gone
	var band := roundf(h * 0.5 / CELL) * CELL
	for s in 3:
		var y0 := at.y + (h - band) * 0.5 * s
		var x := -8.0 * _h(s, 20 + line)
		var end := w - 14.0 * _h(s, 30 + line)
		var phase := TAU * _h(s, 40 + line)
		while x < end:
			var wob := roundf(sin(x * 0.03 + phase) * 1.6) * 2.0
			var p := Vector2(at.x + roundf(x / CELL) * CELL, roundf(y0 + wob))
			if gone <= 0.0:
				draw_rect(Rect2(p, Vector2(CELL, band)), Pal.VOID)
			else:
				for k in int(band / CELL):
					var keep := (x - front + FEATHER) / FEATHER
					if keep > _h(int(x / CELL) + s * 997, k + line * 31):
						draw_rect(Rect2(p + Vector2(0, k * CELL), Vector2(CELL, CELL)), Pal.VOID)
			x += CELL


# --- 2: zaszyta zakładka ---

func _flap() -> void:
	var w := _text_x + _text_w + 8.0
	var h := (size.y - 8.0) * (1.0 - gone)
	if h < 6.0:
		return
	var r := Rect2(0, 2, w, h)
	draw_rect(Rect2(r.position + Vector2(5, 5), r.size), Pal.FLESH)
	draw_rect(r, Pal.FLESH_DARK)
	draw_rect(r.grow(-2), Pal.BONE_SHADE)
	if gone <= 0.0:  # odchylony róg z numerem „?”
		var c := r.end - Vector2(2, 2)
		var k := 40.0
		draw_colored_polygon(PackedVector2Array([c - Vector2(k, 0), c - Vector2(0, k), c + Vector2(2, 2)]), Pal.BONE)
		draw_colored_polygon(PackedVector2Array([c - Vector2(k, 0), c - Vector2(0, k), c - Vector2(k, k)]), Pal.FLESH)
		_mark("?", c - Vector2(17, 24), 16, Pal.SCAB)
	var x := 14.0
	while x < w - 20.0:  # szew chirurgiczny
		var up := 3.0 * _h(int(x), 5)
		if gone * w <= x:
			draw_line(Vector2(x, 12 - up), Vector2(x + 8, 22 - up), Pal.SCAB, 3.0)
			draw_line(Vector2(x + 8, 12 - up), Vector2(x, 22 - up), Pal.SCAB, 3.0)
		x += 26.0
	if gone > 0.2:
		return
	_disc(SEAL_C + Vector2(2, 3), 28.0, Pal.FLESH_DARK)
	_disc(SEAL_C, 28.0, Pal.SCAB)
	_disc(SEAL_C - Vector2(1, 1), 24.0, Pal.BLOOD)
	_mark("?", SEAL_C - Vector2(20, 21), 32, Pal.BONE, 44.0)
	_mark(tr("UI_FILE_HIDDEN"), Vector2(_text_x, 34), 24, Pal.FLESH_DARK)


## Krążek ze schodkami (bez antyaliasingu).
func _disc(c: Vector2, rad: float, col: Color) -> void:
	var y := -rad
	while y < rad:
		var half := roundf(sqrt(maxf(0.0, rad * rad - (y + 1.0) * (y + 1.0))) / 2.0) * 2.0
		draw_rect(Rect2(c.x - half, c.y + y, half * 2.0, 2.0), col)
		y += 2.0


# --- 3: szczebel we mgle ---

func _mist() -> void:
	var tex := UiAssets.texture(&"undevil_stamp")
	var cell := Rect2(_text_x + _text_w - StaffFileRow.STAMP_W - 12.0, 12, StaffFileRow.STAMP_W, 90)
	draw_texture_rect(tex, cell, false, Color(Pal.FLESH_DARK, 0.22 * (1.0 - gone)))
	if gone <= 0.0:
		_mark("?", Vector2(0, 28), 48, Pal.FLESH, 80.0)
		_mark(tr("UI_FILE_RUNG"), Vector2(_text_x, 14), 24, Pal.FLESH_DARK)
	var y := 44.0
	while y < 66.0:
		var x := 0.0
		while x < _text_w - 230.0:
			var d := (1.0 - x / (_text_w - 230.0)) * 0.75 * (1.0 - gone)
			if d > _h(int(x / CELL), int(y / CELL)):
				draw_rect(Rect2(_text_x + x, y, CELL, CELL), Pal.FLESH)
			x += CELL
		y += CELL
