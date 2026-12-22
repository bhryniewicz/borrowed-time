# StaffFileVeil – utajniona pozycja w AKTACH PRACOWNIKA (uwagi autora 23.12.2026): „?” tylko w miejscu ikony, a zamiast
# nazwy i opisu wpis BRAK UPRAWNIEŃ i druk, który się rozsypuje w ziarna. Bez pieczątki. Dwa wyglądy (`style`):
#   1 – wpis w miejscu nazwy, pod nim dwie linijki zaczernionych słów; każda urywa się gdzie indziej i kończy
#       przerywaną linią,
#   2 – jedna linijka na osi wiersza: druk rozsypuje się z obu stron ku środkowi, a w wyrwie stoi wpis.
# Odsłonięcie: ziarna rozwiewają się od lewej, a prawdziwy wpis wychodzi spod spodu.
# Tylko wygląd: cenę i warunek wiersz pokazuje zawsze. `gone` 0 – zasłonięte, 1 – odsłonięte.
class_name StaffFileVeil
extends Control

const GRAIN := 4.0
const FEATHER := 160.0  # szerokość rozwiewanej krawędzi
const DASH := 8.0
const LINES: Array[float] = [56.0, 76.0]  # wygląd 1: linijki druku, ich wysokość i miejsce urwania (część szerokości)
const LINE_H := 12.0
const LINE_STOP: Array[float] = [0.74, 0.52]
const DASH_FROM := 0.8  # przerywana linia zaczyna się już w ostatnich ziarnach
const WORD := Vector2i(9, 26)  # długość zaczernionego słowa w ziarnach
const GAP_H := 24.0  # wygląd 2: wysokość druku, odstęp wpisu od linii, część szerokości na ziarna z jednej strony
const GAP_PAD := 20.0
const GAP_PART := 0.62
const ASK_PX := 6.0
const ASK := [".###.", "##.##", "...##", "..##.", "..##.", ".....", "..##."]

static var style := 2  # przełącza tylko sonda (staff_file_probe.gd: --veil)

var gone := 0.0:
	set(v):
		gone = v
		visible = v < 1.0
		queue_redraw()
var noted := false  # pod spodem stoi uwaga z listą wymagań – mniej miejsca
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


## Widoczność prawdziwego wpisu pod spodem – wraca w drugiej połowie odsłaniania.
func under_alpha() -> float:
	return clampf(gone * 2.0 - 1.0, 0.0, 1.0) if visible else 1.0


func _kill() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()


## Powtarzalny szum 0..1 (bez RNG gry).
func _h(a: int, b: int) -> float:
	return float(absi(hash(Vector3i(a, b, _seed))) % 1000) / 1000.0


func _draw() -> void:
	var a := clampf(1.0 - gone * 2.0, 0.0, 1.0)
	_ask(Color(Pal.FLESH, a))
	if style == 2:
		_draw_gap(a)
	else:
		_draw_torn(a)


func _draw_torn(a: float) -> void:
	var up := 8.0 if noted else 0.0
	_mark(Vector2(_text_x, StaffFileRow.TITLE_Y - up), Color(Pal.FLESH_DARK, a))
	for i in (1 if noted else LINES.size()):
		_words(Vector2(_text_x, LINES[i] - up), i)


## Linijka zaczernionych słów: z lewej pełne, dalej coraz rzadsze; za urwaniem przerywana linia do końca kolumny.
func _words(at: Vector2, no: int) -> void:
	var stop := _text_w * LINE_STOP[no]
	var word := 0
	var left := WORD.x + int(_h(no, 500) * (WORD.y - WORD.x))
	for i in int(_text_w / GRAIN):
		var x := i * GRAIN
		left -= 1
		if left < 0:  # odstęp między słowami
			word += 1
			left = WORD.x + int(_h(no, 500 + word) * (WORD.y - WORD.x))
		elif x < stop:
			_grains(at + Vector2(x, 0), LINE_H, i + no * 1000, clampf(1.25 - 1.35 * x / stop, 0.0, 1.0) * _keep(x))
		if x >= stop * DASH_FROM:
			_dash(at + Vector2(x, LINE_H * 0.5 - 1.0), x, i + no * 1000)


func _draw_gap(a: float) -> void:
	var y := roundf(size.y * (0.33 if noted else 0.5))
	var w := _width()
	var x0 := roundf((_text_w - w) * 0.5)
	_mark(Vector2(_text_x + x0, y - 15.0), Color(Pal.FLESH_DARK, a))
	x0 -= GAP_PAD
	for i in int(_text_w / GRAIN):
		var x := i * GRAIN
		var out := minf(x, _text_w - GRAIN - x)  # odległość od bliższego końca linijki
		if out > x0 - GRAIN:
			continue
		_grains(Vector2(_text_x + x, y - GAP_H * 0.5), GAP_H, i,
			clampf(1.2 - 1.2 * out / (x0 * GAP_PART), 0.0, 1.0) * _keep(x))
		if out > x0 * GAP_PART * 0.8:
			_dash(Vector2(_text_x + x, y - 1.0), out, i)


## Ile pasa zostało w `x`, gdy zasłona schodzi od lewej.
func _keep(x: float) -> float:
	return clampf((x - (_text_w + FEATHER) * gone + FEATHER) / FEATHER, 0.0, 1.0) if gone > 0.0 else 1.0


func _grains(at: Vector2, h: float, col: int, full: float) -> void:
	for k in int(h / GRAIN):
		if full > _h(col, k):
			draw_rect(Rect2(at + Vector2(0, k * GRAIN), Vector2(GRAIN, GRAIN)), Pal.FLESH)


func _dash(at: Vector2, phase: float, col: int) -> void:
	if fposmod(phase, DASH * 2.0) < DASH and _keep(at.x - _text_x) > _h(col, 99):
		draw_rect(Rect2(at, Vector2(GRAIN, 2)), Pal.FLESH)


func _ask(col: Color) -> void:
	var o := Vector2(StaffFileRow.ICON_X + (StaffFileRow.ICON - 5.0 * ASK_PX) * 0.5,
		(size.y - ASK.size() * ASK_PX) * 0.5).round()
	for r in ASK.size():
		for c in 5:
			if str(ASK[r])[c] == "#":
				draw_rect(Rect2(o + Vector2(c, r) * ASK_PX, Vector2(ASK_PX, ASK_PX)), col)


func _mark(at: Vector2, col: Color) -> void:
	var f := get_theme_font(&"font", &"LabelPlaque")
	draw_string(f, (at + Vector2(0, f.get_ascent(24))).round(), tr("UI_FILE_VEIL").to_upper(),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 24, col)


func _width() -> float:
	var f := get_theme_font(&"font", &"LabelPlaque")
	return f.get_string_size(tr("UI_FILE_VEIL").to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
