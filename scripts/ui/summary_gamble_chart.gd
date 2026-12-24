# SummaryGambleChart – notowanie premii na aneksie do raportu (propozycja, 23.12.2026). Dwie szyny = dwa wyniki: górna
# (wygrana) i dolna (zero), między nimi w prawdziwej proporcji poziom postawionej premii. Po prawej metka z aktualną
# kwotą jeździ po osi i na końcu trafia w jeden z wyników. `run(won)` kreśli linię: szybko, potem coraz wolniej, stoi
# w połowie i dopiero wtedy idzie w górę albo w dół – do tej chwili rysunek jest identyczny dla wygranej i przegranej
# (żadnego „prawie się udało”). Wynik przychodzi z zewnątrz – tu niczego się nie losuje. „Ogranicz ruch” – od razu
# koniec.
class_name SummaryGambleChart
extends Control

signal ended

const SIZE := Vector2(520, 204)  # pole siatki 324 px (gen_summary_gamble.py: PLOT) + metka i wyniki
const PLOT_W := 324.0
const RAIL_TOP := 30.0
const RAIL_BOT := 174.0
const LINE_X := 300.0  # koniec linii; dalej kreska do metki
const POINTS := 80
const BREAK := 74  # od tego punktu linia zna wynik
## Kurs przed rozstrzygnięciem: [miejsce 0…1, wysokość 0…1]; pierwszy punkt = stawka
const COURSE := [[0.10, 0.74], [0.18, 0.44], [0.28, 0.86], [0.38, 0.20], [0.46, 0.52], [0.55, 0.36], [0.66, 0.78],
	[0.76, 0.24], [0.84, 0.56], [0.925, 0.50]]
const JAG := 0.055
const DRAW_S := 1.5  # całe losowanie (autor 24.12.2026: krócej)
## Tempo: [koniec odcinka jako część DRAW_S, dokąd doszła linia 0…1, wykładnik zwalniania]
const PACE := [[0.56, 0.76, 1.15], [0.92, 0.925, 2.0], [1.0, 1.0, 1.0]]
const TAG := Rect2(330, -19, 84, 38)
const TAG_PX := 26
const OUT_X := 420.0
const OUT_W := 108.0
const OUT_H := 60.0
const OUT_PX := 34
const CHANCE_PX := 17
const INK_W := 4.5
const DASH := 9.0
const CLICK_S := 0.055
const UNDER_A := 0.3  # linia pod pieczątką

var _stake := 0
var _win := 0
var _pts := PackedFloat32Array()  # wysokości 0…1
var _t := -1.0  # < 0 – oferta, linia jeszcze nie ruszyła
var _won := false
var _over := false
var _ink_a := 1.0
var _settled := false  # leży na niej pieczątka
var _next_click := 0.0
var _tag: Label
var _outs: Array[Control] = []  # [wygrana, zero]


func _init(offer: Dictionary) -> void:
	name = "Chart"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stake = int(offer.get("stake", 0))
	_win = maxi(1, int(offer.get("win", 1)))
	var chance := int(offer.get("chance", 0))
	_outs = [_outcome("+%d" % _win, chance, RAIL_TOP), _outcome("0", 100 - chance, RAIL_BOT)]
	_tag = _text("", TAG_PX, true, Pal.BONE, TAG)
	add_child(_tag)
	_plot()


## Wynik na końcu szyny: kwota i jej szansa.
func _outcome(amount: String, chance: int, y: float) -> Control:
	var c := Control.new()
	c.position = Vector2(OUT_X, y - OUT_H * 0.5)
	c.size = Vector2(OUT_W, OUT_H)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_text(amount, OUT_PX, true, Pal.INK, Rect2(0, 5, OUT_W, 34)))
	c.add_child(_text(String(TranslationServer.translate("UI_SUMMARY_GAMBLE_CHANCE_FMT")).format({"p": chance}),
		CHANCE_PX, false, Pal.SCAB, Rect2(0, 38, OUT_W, 18)))
	add_child(c)
	return c


func _text(s: String, px: int, bold: bool, col: Color, r: Rect2) -> Label:
	var l := LevelPaper.ink(s, px, col, r, HORIZONTAL_ALIGNMENT_CENTER)
	DocFont.apply(l, px, bold)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


# --- przebieg ---

func run(won: bool) -> void:
	_won = won
	_plot()
	_t = 0.0
	_next_click = 0.0
	if Settings.reduce_motion:
		finish()
	queue_redraw()


## Od razu na wyniku (klik w trakcie, „Ogranicz ruch”).
func finish() -> void:
	if _over or _t < 0.0:
		return
	_t = duration()
	_over = true
	_outs[1 if _won else 0].modulate.a = 0.3
	queue_redraw()
	ended.emit()


## Pieczątka uderzyła po prawej, na kwotach i metce: znikają (wynik mówi odcisk i raport), linia blednie.
func settle() -> void:
	_ink_a = UNDER_A
	_settled = true
	_tag.visible = false
	for o in _outs:
		o.visible = false
	queue_redraw()


func running() -> bool:
	return _t >= 0.0 and not _over


static func duration() -> float:
	return DRAW_S


func _process(delta: float) -> void:
	if not running():
		return
	_t += delta
	if _t >= duration():
		finish()
		return
	if _t >= _next_click:
		_next_click = _t + CLICK_S * (1.0 + 2.2 * smoothstep(0.47, 0.91, _t / DRAW_S))  # stuk zwalnia razem z linią
		AudioHub.play("ui_click", {"volume_db": -7.0, "pitch": 0.7 + 0.8 * _height(_reach())})
	queue_redraw()


## Dokąd doszła linia (0…1).
func _reach() -> float:
	var t := _t / DRAW_S
	var t0 := 0.0
	var x0 := 0.0
	for p: Array in PACE:
		if t < float(p[0]):
			var k := (t - t0) / (float(p[0]) - t0)
			return lerpf(x0, p[1], 1.0 - pow(1.0 - k, float(p[2])))
		t0 = p[0]
		x0 = p[1]
	return 1.0


func _plot() -> void:
	_pts.clear()
	var from := Vector2(0.0, float(_stake) / _win)
	var next := 0
	for i in BREAK + 1:
		var u := float(i) / POINTS
		while next < COURSE.size() - 1 and u > float(COURSE[next][0]):
			from = Vector2(COURSE[next][0], COURSE[next][1])
			next += 1
		var to := Vector2(COURSE[next][0], COURSE[next][1])
		var calm := 1.0 - 0.6 * smoothstep(0.80, 0.9, u)
		var jag := (ShareTrackChart.hash01(i * 3 + 5) * 2.0 - 1.0) * JAG * calm if i > 0 else 0.0
		_pts.append(clampf(remap(u, from.x, to.x, from.y, to.y) + jag, 0.06, 0.94))
	var last := _pts[-1]
	var goal := 1.0 if _won else 0.0
	for i in range(BREAK + 1, POINTS + 1):
		_pts.append(lerpf(last, goal, pow(float(i - BREAK) / (POINTS - BREAK), 1.4)))


func _height(u: float) -> float:
	var p := clampf(u, 0.0, 1.0) * POINTS
	var i := mini(int(p), POINTS - 1)
	return lerpf(_pts[i], _pts[i + 1], p - i)


static func _y(h: float) -> float:
	return lerpf(RAIL_BOT, RAIL_TOP, h)


# --- rysunek ---

func _draw() -> void:
	var u := _reach() if _t >= 0.0 else 0.0
	var h := _height(u)
	_dashes(RAIL_TOP, 0.0, OUT_X, Pal.INK, 2.0)
	_dashes(RAIL_BOT, 0.0, OUT_X, Pal.BLOOD, 2.0)
	_dashes(_y(_pts[0]), 0.0, TAG.position.x, Color(Pal.FLESH_DARK, 0.9), 2.0)
	if _over and not _settled:
		var o := _outs[0 if _won else 1]
		draw_rect(Rect2(o.position, o.size).grow(3), Color(Pal.INK if _won else Pal.BLOOD, 0.16))
		draw_rect(Rect2(o.position, o.size).grow(3), Pal.INK if _won else Pal.BLOOD, false, 3.0)
	var tip := Vector2(u * LINE_X, _y(h))
	if _t >= 0.0:
		_draw_line(u, tip)
	draw_circle(tip, 9.0, Pal.VOID, true, -1.0, true)
	draw_circle(tip, 6.0, Pal.ALARM, true, -1.0, true)
	if not _settled:
		_draw_tag(h)


func _draw_line(u: float, tip: Vector2) -> void:
	var line := PackedVector2Array()
	for i in floori(u * POINTS) + 1:
		line.append(Vector2(float(i) / POINTS * LINE_X, _y(_pts[i])))
	line.append(tip)
	for i in line.size() - 1:  # kreskowanie pod linią jak na „Kursie udziałów”
		var p := line[i]
		var end := minf(p.y + 26.0 + 34.0 * ShareTrackChart.hash01(i + 900), RAIL_BOT)
		draw_line(p, Vector2(p.x - 4.0, end), Color(Pal.BLOOD, 0.24 * _ink_a), 2.0, true)
	draw_polyline(line, Color(Pal.SCAB, 0.28 * _ink_a), INK_W + 5.0, true)
	draw_polyline(line, Color(Pal.BLOOD, _ink_a), INK_W, true)


## Metka na osi: aktualna kwota, strzałką w stronę wykresu.
func _draw_tag(h: float) -> void:
	var y := roundf(_y(h))
	var r := Rect2(TAG.position + Vector2(0, y), TAG.size)
	var nose := PackedVector2Array([Vector2(r.position.x - 12.0, y), r.position, Vector2(r.position.x, r.end.y)])
	var col := Pal.VOID if h > 0.0 else Pal.BLOOD
	draw_colored_polygon(nose, col)
	draw_rect(r, col)
	var n := roundi(h * _win)
	_tag.text = "+%d" % n if n > 0 else "0"
	_tag.position = r.position + Vector2(0, 2)


func _dashes(y: float, x0: float, x1: float, col: Color, w: float) -> void:
	var x := x0
	while x < x1:
		draw_line(Vector2(x, y), Vector2(minf(x + DASH, x1), y), col, w)
		x += DASH * 1.7
