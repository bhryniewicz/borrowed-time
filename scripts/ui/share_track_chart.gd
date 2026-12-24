# ShareTrackChart – tusz na papierze ekranu „kurs udziałów” (propozycja, v2 24.12.2026): jedna linia krwią, która
# nigdy nie spada, a za nią prognoza ołówkiem. Współrzędne: x rośnie w prawo, y w dół; trend wspina się coraz
# stromiej (SLOPE), a ekran jedzie kadrem za linią, więc ta nigdy nie wychodzi poza papier. Między progami kurs
# rośnie nierówno: wolniej i szybciej, z jednym skokiem na odcinek – każdy krok jest w górę.
# Tor to poziomy kursu. Większość coś odblokowuje (kamień: 1–3 karteczki przy jednym punkcie), reszta to same kreski
# na linii; odstępy wychodzą nierówne, bo grupa karteczek zajmuje więcej miejsca. Rysunek jest stały (liczony z
# numeru punktu). Nic nie liczy zasad – progi dostaje z danych ekranu.
class_name ShareTrackChart
extends Control

const LEVEL_X := 100.0  # najmniejszy odstęp poziomów
const GROUP_GAP := 40.0  # między grupami karteczek
const NOTE_PITCH := 166.0  # karteczka od karteczki w grupie
const START_X := 60.0  # debiut: zero udziałów
const TAIL := 260.0  # papier za ostatnim kamieniem
const SLOPE := Vector2(0.19, 0.262)  # wspinanie na początku i na końcu toru
const DX := 10.0  # punkt wykresu co tyle px
const JITTER := 7.0  # kamień nad / pod trendem
const STEP_MIN := 0.12  # najwolniejszy krok (nigdy zero ani w dół)
const SURGE := Vector2(3.4, 0.055)  # skok w każdym odcinku: siła i szerokość (część odcinka)
const PENCIL_K := 0.45  # prognoza jest równiejsza niż prawdziwy kurs
const INK_W := 6.0
const PENCIL_W := 3.0
const DASH := Vector2(14, 9)
const DOT := 9.0
const TICK := 9.0  # pół kreski poziomu, który nic nie daje
const FORECAST_PX := 19
const FORECAST_AT := Vector2(330, 26)  # od czubka pióra, pod linią prognozy
const VIEW_PAD := 160.0  # zapas rysunku za brzegiem kadru

var thresholds: Array[int] = []  # progi wszystkich poziomów
var stones: Array[int] = []  # numery poziomów, które coś odblokowują
var ink_x := START_X  # dokąd doszła linia

var _view := Rect2(0, 0, 1920, 1080)  # widoczny kadr (px świata)
var _xs := PackedFloat32Array()  # położenie poziomów
var _pts := PackedVector2Array()
var _pencil := PackedVector2Array()
var _pencil_layer: Control
var _ink: Control
var _forecast: Label


## `counts` – ile rzeczy odblokowuje każdy poziom (0 – żadnej).
func setup(p_thresholds: Array[int], counts: Array[int]) -> void:
	thresholds = p_thresholds
	_lay(counts)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plot()
	_pencil_layer = _layer("Pencil", _draw_pencil)
	_ink = _layer("Ink", _draw_ink)
	_forecast = StaffFileBits.typed(tr("UI_SHARES_FORECAST"), FORECAST_PX, Pal.FLESH_DARK)
	add_child(_forecast)
	set_ink(START_X)


# --- geometria ---

func end_x() -> float:
	return _xs[-1] + TAIL


## Wysokość trendu: parabola, im dalej, tym stromiej w górę.
func trend(x: float) -> float:
	return -x * (SLOPE.x + (SLOPE.y - SLOPE.x) * x / (2.0 * end_x()))


## Nachylenie trendu w `x` (px w górę na px w prawo).
func slope(x: float) -> float:
	return lerpf(SLOPE.x, SLOPE.y, clampf(x / end_x(), 0.0, 1.0))


## Poziomy na osi x: co najmniej LEVEL_X od siebie, a grupy karteczek tak, żeby na siebie nie zachodziły.
func _lay(counts: Array[int]) -> void:
	var x := START_X
	var edge := -GROUP_GAP + NOTE_PITCH * 0.25
	for i in thresholds.size():
		x += LEVEL_X
		if counts[i] > 0:
			var half := (ShareTrackNote.SIZE.x + (counts[i] - 1) * NOTE_PITCH) * 0.5
			x = maxf(x, edge + GROUP_GAP + half)
			stones.append(i)
			edge = x + half
		x = START_X + ceilf((x - START_X) / DX) * DX
		_xs.append(x)


func level_x(i: int) -> float:
	return START_X if i < 0 else _xs[i]


## Punkt kamienia `k` na linii (−1 – debiut).
func mile(k: int) -> Vector2:
	var x := START_X if k < 0 else _xs[stones[k]]
	return Vector2(x, trend(x) + (hash01(k * 7 + 3) * 2.0 - 1.0) * (JITTER if k >= 0 else 0.0))


## Ile udziałów odpowiada miejscu `x` (między progami równo).
func shares_at(x: float) -> int:
	var i := level_at(x)
	if i >= thresholds.size() - 1:
		return thresholds[-1]
	var a := level_x(i)
	var lo := 0 if i < 0 else thresholds[i]
	return roundi(lerpf(lo, thresholds[i + 1], clampf((x - a) / (_xs[i + 1] - a), 0.0, 1.0)))


func x_of(shares: int) -> float:
	var prev := 0
	for i in thresholds.size():
		if shares < thresholds[i]:
			var a := level_x(i - 1)
			return lerpf(a, _xs[i], float(maxi(0, shares) - prev) / maxf(1.0, thresholds[i] - prev))
		prev = thresholds[i]
	return _xs[-1]


## Ostatni poziom na lewo od `x` (włącznie); −1 – żaden.
func level_at(x: float) -> int:
	return _xs.bsearch(x + 0.01, false) - 1


## Ostatni kamień na lewo od `x` (włącznie); −1 – żaden.
func stone_at(x: float) -> int:
	return stones.bsearch(level_at(x), false) - 1


func point_at(x: float) -> Vector2:
	return Vector2(x, _y_on(_pts, x))


func _y_on(line: PackedVector2Array, x: float) -> float:
	var u := clampf((x - START_X) / DX, 0.0, line.size() - 1.001)
	return lerpf(line[int(u)].y, line[int(u) + 1].y, u - int(u))


## Stała „losowość” rysunku 0…1 (bez Rng – to wygląd, nie gra).
static func hash01(n: int) -> float:
	return absf(fmod(sin(n * 12.9898 + 4.137) * 43758.5453, 1.0))


## Punkty wykresu: w każdym odcinku same kroki w górę (`_climb`), za ostatnim kamieniem – sam trend.
func _plot() -> void:
	var last := stones.size() - 1
	var seg := -2
	var part := PackedFloat32Array()
	for i in int((end_x() - START_X) / DX) + 1:
		var x := START_X + i * DX
		var k := stone_at(x)
		if k >= last:
			var y := mile(last).y + trend(x) - trend(mile(last).x)
			_pts.append(Vector2(x, y))
			_pencil.append(Vector2(x, y))
			continue
		var a := mile(k)
		var b := mile(k + 1)
		if k != seg:
			seg = k
			part = _climb(k, roundi((b.x - a.x) / DX))
		var u := (x - a.x) / (b.x - a.x)
		var up := part[roundi((x - a.x) / DX)]
		_pts.append(Vector2(x, lerpf(a.y, b.y, up)))
		_pencil.append(Vector2(x, lerpf(a.y, b.y, lerpf(u, up, PENCIL_K))))


## Droga w górę 0…1 w `n` krokach: dodatnie kroki różnej wielkości i jeden skok.
func _climb(k: int, n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	var at := lerpf(0.25, 0.8, hash01(k + 51))
	for j in n:
		var step := STEP_MIN + pow(hash01(k * 91 + floori(j / 2.0) + 17), 3.0) * 1.8
		step += SURGE.x * exp(-pow(((j + 0.5) / n - at) / SURGE.y, 2.0))
		out.append(out[-1] + step)
	for j in out.size():
		out[j] /= out[-1] if j < out.size() - 1 else 1.0
	out[-1] = 1.0
	return out


# --- tusz ---

func _layer(p_name: String, painter: Callable) -> Control:
	var c := Control.new()
	c.name = p_name
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		c.draw_set_transform(-_view.position)
		painter.call())
	add_child(c)
	return c


## Kadr kamery (px świata): warstwy tuszu przesuwają się pod niego i rysują od nowa.
func look(r: Rect2) -> void:
	_view = r
	for c: Control in [_pencil_layer, _ink]:
		c.position = r.position
		c.size = r.size
		c.queue_redraw()


func _seen(x: float) -> bool:
	return x > _view.position.x - VIEW_PAD and x < _view.end.x + VIEW_PAD


## Linia krwi do `x`; reszta zostaje prognozą.
func set_ink(x: float) -> void:
	ink_x = x
	_pencil_layer.queue_redraw()
	_ink.queue_redraw()
	_forecast.visible = x < _xs[-1] - FORECAST_AT.x
	var at := x + FORECAST_AT.x
	_forecast.position = Vector2(at, _y_on(_pencil, at) + FORECAST_AT.y)
	_forecast.rotation = -atan(slope(at))


func _draw_pencil() -> void:
	var x := ink_x + 8.0
	var last := _pencil[-1].x
	while x < last:
		if not _seen(x):
			x += DASH.x + DASH.y
			continue
		var seg := PackedVector2Array()
		for s in 4:
			var px := minf(x + DASH.x * s / 3.0, last)
			seg.append(Vector2(px, _y_on(_pencil, px)))
		_pencil_layer.draw_polyline(seg, Color(Pal.FLESH_DARK, 0.95), PENCIL_W, true)
		x += DASH.x + DASH.y
	for i in thresholds.size():
		if _xs[i] > ink_x + 0.5 and _seen(_xs[i]) and not stones.has(i):
			_draw_tick(_pencil_layer, _xs[i], Pal.FLESH_DARK)


func _draw_ink() -> void:
	var line := PackedVector2Array()
	var first := 0  # numer punktu – stały odcisk kreski przy przewijaniu
	for i in _pts.size():
		if _pts[i].x >= ink_x:
			break
		if _seen(_pts[i].x):
			line.append(_pts[i])
			first = i
	first -= line.size() - 1
	if _seen(ink_x):
		line.append(point_at(ink_x))
	if line.size() < 2:
		return
	# kreskowanie piórem pod linią – im dalej w dół, tym bledsze
	for i in line.size() - 1:
		var h := 46.0 + 54.0 * hash01(first + i + 900)
		var d := Vector2(-h * 0.12, h / 3.0)
		for s in 3:
			_ink.draw_line(line[i] + d * s, line[i] + d * (s + 1), Color(Pal.BLOOD, [0.42, 0.26, 0.12][s]), 2.0, true)
	_ink.draw_polyline(line, Color(Pal.SCAB, 0.30), INK_W + 7.0, true)  # wsiąka w papier
	for i in line.size() - 1:  # nierówny nacisk stalówki
		var w := INK_W * lerpf(0.85, 1.15, hash01(first + i + 60))
		_ink.draw_line(line[i], line[i + 1], Pal.BLOOD, w, true)
		_ink.draw_circle(line[i + 1], w * 0.5, Pal.BLOOD, true, -1.0, true)
	for i in thresholds.size():
		if _xs[i] > ink_x + 0.5 or not _seen(_xs[i]):
			continue
		if stones.has(i):
			var p := mile(stones.find(i))
			_ink.draw_circle(p, DOT + 3.0, Pal.VOID, true, -1.0, true)
			_ink.draw_circle(p, DOT, Pal.ALARM, true, -1.0, true)
		else:
			_draw_tick(_ink, _xs[i], Pal.VOID)


## Poziom, który nic nie odblokowuje: sama kreska w poprzek linii.
func _draw_tick(on: Control, x: float, col: Color) -> void:
	var p := Vector2(x, _y_on(_pts if x <= ink_x else _pencil, x))
	on.draw_line(p - Vector2(0, TICK), p + Vector2(0, TICK), col, 3.0, true)
