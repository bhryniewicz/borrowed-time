# WERSJA 1 (23.12.2026) – poprzedni koncept, zostaje do porównania na prośbę autora; nowy: share_track_chart.gd.
# ShareTrackChartV1 – świat ekranu „kurs udziałów” (propozycja, 23.12.2026): arkusze milimetrowe doklejane jeden za
# drugim, każdy wyżej (kurs wyrósł z papieru), a na nich notowania firmy. Odcinek osiągnięty = linia krwią z
# kreskowaniem i pełne słupki obrotu; dalej prognoza ołówkiem (przerywana, spokojniejsza) i puste słupki.
# Współrzędne: x rośnie w prawo, trend wspina się o RISE na arkusz. Ząbki są stałe (liczone z numeru punktu),
# kamienie leżą zawsze coraz wyżej. Nic nie liczy zasad – progi dostaje z danych ekranu.
class_name ShareTrackChartV1
extends Control

const SHEET := Vector2(1180, 760)  # gen_share_track.py: SHEET
const SHEETS: Array[StringName] = [&"share_sheet_1", &"share_sheet_2", &"share_sheet_3"]
const STEP_X := 1120.0  # arkusz na arkusz (zakładka 60 px)
const RISE := 320.0
const BASE_Y := 620.0  # trend na lewym brzegu pierwszego arkusza
const PER_SHEET := 4
const GAP_X := 280.0  # kamień od kamienia
const FIRST_X := 240.0
const START_X := 74.0  # debiut: zero udziałów
const DX := 10.0  # punkt wykresu co tyle px
const JAG := 17.0  # skok między punktami
const CRASH := Vector2(26, 58)  # krach w każdym odcinku: najmniej, najwięcej
const JITTER := 14.0  # kamień nad / pod trendem
const PENCIL_K := 0.3  # prognoza ma łagodniejsze ząbki
const INK_W := 6.0
const PENCIL_W := 3.0
const DASH := Vector2(14, 9)
const BAR := Vector2(24, 14)  # odstęp i szerokość słupka obrotu
const BAR_Y := 722.0
const BAR_H := Vector2(10, 52)
const SCALE_Y: Array[float] = [184.0, 344.0, 504.0]  # podziałka na lewym brzegu arkusza
const SCALE_X := 46.0
const SCALE_PX := 19
const SHADOW := Vector2(9, 12)
const SHADOW_A := 0.6
const TAPE := Vector2(92, 34)  # taśma klejąca na łączeniu arkuszy
const DOT := 9.0
const FORECAST_PX := 19
const FORECAST_AT := Vector2(150, 30)  # od czubka pióra, pod linią prognozy
const MINI_JAG := 3.5  # na minimapie ząbki są powiększone – inaczej wykres byłby kreską
# Warstwy tuszu leżą nad arkuszami i jadą razem z kadrem (`look`): rysują tylko to, co widać.
const Z_INK := 1
const VIEW_PAD := 160.0  # zapas rysunku za brzegiem ekranu

var thresholds: Array[int] = []
var ink_x := START_X  # dokąd doszła linia

var _view := Rect2(0, 0, 1920, 1080)  # widoczny kadr (px świata)
var _pts := PackedVector2Array()
var _pencil := PackedVector2Array()
var _bars: Control
var _pencil_layer: Control
var _ink: Control
var _forecast: Label


func setup(p_thresholds: Array[int]) -> void:
	thresholds = p_thresholds
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plot()
	for k in sheet_count():
		_add_sheet(k)
	_bars = _layer("Bars", _draw_bars)
	_pencil_layer = _layer("Pencil", _draw_pencil)
	_ink = _layer("Ink", _draw_ink)
	_forecast = StaffFileBits.typed(tr("UI_SHARES_FORECAST"), FORECAST_PX, Pal.FLESH_DARK)
	_forecast.rotation = atan2(-RISE, STEP_X)
	_forecast.z_index = Z_INK
	add_child(_forecast)
	set_ink(START_X)


# --- geometria ---

func sheet_count() -> int:
	return maxi(1, ceili(float(thresholds.size()) / PER_SHEET))


func end_x() -> float:
	return (sheet_count() - 1) * STEP_X + SHEET.x


static func trend(x: float) -> float:
	return BASE_Y - x * RISE / STEP_X


static func mile_x(i: int) -> float:
	return FIRST_X + i * GAP_X


## Punkt kamienia `i` na linii (−1 – debiut).
func mile(i: int) -> Vector2:
	if i < 0:
		return Vector2(START_X, trend(START_X))
	return Vector2(mile_x(i), trend(mile_x(i)) + (hash01(i * 7 + 3) * 2.0 - 1.0) * JITTER)


## Ile udziałów odpowiada miejscu `x` (między progami równo).
func shares_at(x: float) -> int:
	if x >= mile_x(thresholds.size() - 1):
		return thresholds[-1]
	var i := index_at(x)
	var a := mile(i).x
	var lo := 0 if i < 0 else thresholds[i]
	return roundi(lerpf(lo, thresholds[i + 1], clampf((x - a) / (mile(i + 1).x - a), 0.0, 1.0)))


func x_of(shares: int) -> float:
	var prev := 0
	for i in thresholds.size():
		if shares < thresholds[i]:
			var a := mile(i - 1).x
			return lerpf(a, mile(i).x, float(maxi(0, shares) - prev) / maxf(1.0, thresholds[i] - prev))
		prev = thresholds[i]
	return mile_x(thresholds.size() - 1)


## Ostatni kamień na lewo od `x` (włącznie); −1 – żaden.
func index_at(x: float) -> int:
	return clampi(floori((x - FIRST_X + 0.01) / GAP_X), -1, thresholds.size() - 1)


func point_at(x: float) -> Vector2:
	return Vector2(x, _y_on(_pts, x))


## Linia w ułamkach całego wykresu (0…1, y w dół) – dla minimapy.
func outline(step: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var pad := CRASH.y * MINI_JAG
	var top := trend(_pts[-1].x) - pad
	var h := trend(START_X) + pad - top
	for i in range(0, _pts.size(), step):
		var p := _pts[i]
		var y := trend(p.x) + (p.y - trend(p.x)) * MINI_JAG
		out.append(Vector2((p.x - START_X) / (_pts[-1].x - START_X), clampf((y - top) / h, 0.0, 1.0)))
	return out


func _y_on(line: PackedVector2Array, x: float) -> float:
	var u := clampf((x - START_X) / DX, 0.0, line.size() - 1.001)
	return lerpf(line[int(u)].y, line[int(u) + 1].y, u - int(u))


## Stała „losowość” rysunku 0…1 (bez Rng – to wygląd, nie gra).
static func hash01(n: int) -> float:
	return absf(fmod(sin(n * 12.9898 + 4.137) * 43758.5453, 1.0))


## Punkty wykresu: między kamieniami błądzenie sprowadzone do zera na końcach + jeden krach z odbiciem.
func _plot() -> void:
	var seg := -2
	var steps: Array[float] = []
	for i in int((end_x() - 40.0 - START_X) / DX) + 1:
		var x := START_X + i * DX
		var k := mini(index_at(x), thresholds.size() - 2)
		var a := mile(k)
		var b := mile(k + 1)
		if k != seg:
			seg = k
			steps = _walk(k, int((b.x - a.x) / DX) + 1)
		var u := clampf((x - a.x) / (b.x - a.x), 0.0, 1.0)
		var at := u * (steps.size() - 1)
		var w := lerpf(steps[int(at)], steps[mini(int(at) + 1, steps.size() - 1)], at - int(at)) - u * steps[-1]
		w += _crash(k, u)
		var base := lerpf(a.y, b.y, u) + minf(0.0, trend(x) - trend(b.x))
		_pts.append(Vector2(x, base + w))
		_pencil.append(Vector2(x, base + w * PENCIL_K))


func _walk(k: int, n: int) -> Array[float]:
	var out: Array[float] = [0.0]
	for j in n:
		out.append(out[-1] + (hash01(k * 91 + j + 17) * 2.0 - 1.0) * JAG)
	return out


## Nagły spadek kursu (w dół = +y) i wolniejsze odbicie; `u` – miejsce w odcinku.
func _crash(k: int, u: float) -> float:
	var c := u - lerpf(0.35, 0.7, hash01(k + 51))
	var fall := clampf(1.0 + c / 0.07, 0.0, 1.0) if c < 0.0 else clampf(1.0 - c / 0.26, 0.0, 1.0)
	return lerpf(CRASH.x, CRASH.y, hash01(k + 77)) * fall * clampf((1.0 - u) * 8.0, 0.0, 1.0)


# --- arkusze ---

func _layer(p_name: String, painter: Callable) -> Control:
	var c := Control.new()
	c.name = p_name
	c.z_index = Z_INK
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		c.draw_set_transform(-_view.position)
		painter.call())
	add_child(c)
	return c


func _add_sheet(k: int) -> void:
	var s := Control.new()
	s.name = "Sheet%d" % (k + 1)
	s.position = Vector2(k * STEP_X, -k * RISE)
	s.size = SHEET
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(s)
	var tex := UiAssets.texture(SHEETS[k % SHEETS.size()], Vector2i(SHEET))
	var sh := LevelPaper.art(tex, Rect2(SHADOW, SHEET))
	sh.modulate = Color(Pal.INK, SHADOW_A)
	s.add_child(sh)
	s.add_child(LevelPaper.art(tex, Rect2(Vector2.ZERO, SHEET)))
	StaffFileBits.band(s, SHEET.x, tr("UI_SHARES_SHEET_FMT").format({"n": k + 1, "max": sheet_count()}), SCALE_X)
	for y in SCALE_Y:
		var x := (BASE_Y - (s.position.y + y)) * STEP_X / RISE
		if x > START_X and x < mile_x(thresholds.size() - 1):
			var l := StaffFileBits.typed(ShareTrackNoteV1.num(shares_at(x)), SCALE_PX, Pal.SCAB)
			StaffFileBits.put(s, l, Rect2(SCALE_X, y - 26.0, 90, 24))
	if k > 0:
		for y: float in [120.0, 560.0]:
			var t := LevelPaper.rect(Rect2(Vector2(30.0, y) - TAPE * 0.5, TAPE), Color(Pal.BONE_SHADE, 0.62))
			t.pivot_offset = TAPE * 0.5
			t.rotation = (hash01(k * 5 + int(y)) - 0.5) * 0.24
			s.add_child(t)


# --- tusz ---

## Kadr kamery (px świata): warstwy tuszu przesuwają się pod niego i rysują od nowa.
func look(r: Rect2) -> void:
	_view = r
	for c: Control in [_bars, _pencil_layer, _ink]:
		c.position = r.position
		c.size = r.size
		c.queue_redraw()


func _seen(x: float) -> bool:
	return x > _view.position.x - VIEW_PAD and x < _view.end.x + VIEW_PAD


## Linia krwi do `x`; reszta zostaje prognozą.
func set_ink(x: float) -> void:
	ink_x = x
	_bars.queue_redraw()
	_pencil_layer.queue_redraw()
	_ink.queue_redraw()
	_forecast.visible = x < mile_x(thresholds.size() - 1) - 260.0
	_forecast.position = Vector2(x + FORECAST_AT.x, _y_on(_pencil, x + FORECAST_AT.x) + FORECAST_AT.y)


func _draw_bars() -> void:
	for k in sheet_count():
		var o := Vector2(k * STEP_X, -k * RISE)
		var x := 104.0 if k > 0 else START_X + 16.0
		while x < STEP_X - 6.0:
			var wx := o.x + x
			var h := lerpf(BAR_H.x, BAR_H.y, hash01(int(wx / BAR.x) + 400) ** 1.6)
			var r := Rect2(wx, o.y + BAR_Y - h, BAR.y, h)
			x += BAR.x
			if not _seen(wx):
				continue
			if wx <= ink_x:
				_bars.draw_rect(r, Color(Pal.SCAB, 0.82))
			else:
				_bars.draw_rect(r, Color(Pal.FLESH_DARK, 0.6), false, 2.0)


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
	for i in line.size() - 1:  # nacisk stalówki: w dół grubo, w górę cieniej
		var w := INK_W * (1.25 if line[i + 1].y > line[i].y else 0.85) * lerpf(0.85, 1.15, hash01(first + i + 60))
		_ink.draw_line(line[i], line[i + 1], Pal.BLOOD, w, true)
		_ink.draw_circle(line[i + 1], w * 0.5, Pal.BLOOD, true, -1.0, true)
	for i in thresholds.size():
		var p := mile(i)
		if p.x <= ink_x + 0.5 and _seen(p.x):
			_ink.draw_circle(p, DOT + 3.0, Pal.VOID, true, -1.0, true)
			_ink.draw_circle(p, DOT, Pal.ALARM, true, -1.0, true)
