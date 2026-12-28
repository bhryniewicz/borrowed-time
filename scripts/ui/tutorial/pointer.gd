# Zakreślacz samouczka (29.12.2026): wskazany element dostaje pociągnięcie jaskrawą czerwienią (Pal.ALARM), rysowane
# stopniowo w _draw. Rzeczy na ciemnym tle – pasy w trybie dodawania (cyfry i ikony zostają czytelne), pole na druku –
# pas zwykły, a duże druki i automat – taki sam gruby pas dookoła. Reszta ekranu miękko gaśnie.
# Gdy gracz ma w cel kliknąć, pas lekko pulsuje. Nie łapie myszy – klik trafia w prawdziwy przycisk.
# „Ogranicz ruch”: pas od razu gotowy, bez pulsu.
extends Control

const SHADER := preload("res://shaders/tutorial_vignette.gdshader")
const MAX := 4  # MAX_SPOTS shadera
const DIM_STOP := 0.5  # zegar stoi
const DIM_RUN := 0.14  # gra idzie dalej – ma być widoczna
const FADE_S := 0.25
const WAIT_S := 0.12
const SPEED := 1100.0  # px pasa na sekundę
const STROKE_S := Vector2(0.16, 0.8)  # najkrócej, najdłużej
const HOP_S := 0.07  # do następnego pociągnięcia
const OUT_S := 0.2
const FOLLOW := 14.0  # jak szybko pas dogania ruchomy cel
const JUMP := 200.0  # dalej to już inny cel – od nowa
const LIGHT := 1.35  # plama światła względem celu
const SOUND := "papyrus_line"
const PAPER: Array[String] = ["permits", "forms", "reward", "offer"]  # cele na papierze
const BIG := 170.0  # od takiego krótszego boku pas idzie dookoła
const TIP := 58.0  # szerokość końcówki
const LAP := 8.0  # pociągnięcia zachodzą na siebie
const PAD := 8.0
const RING_W := 20.0
const RING_PAD := 9.0  # sąsiednie druki dzieli 48 px
const RING_R := 26.0
const OVER := 60.0  # pętla zachodzi na swój początek
const STEP := 12.0
const WOBBLE := 1.8
const SLANT := 0.22  # ścięta końcówka
const A_GLOW := 0.6
const A_PAPER := 0.5
const A_RING := 0.78
const STREAKS := 4
const PULSE_S := 1.1
const PULSE := 0.22

var rects: Array[Rect2] = []  # wskazane teraz
var _names: Array[String] = []
var _dim: ColorRect
var _mat := ShaderMaterial.new()
var _glow: Control  # pasy na ciemnym
var _ink: Control  # pasy na papierze i dookoła
var _a := 0.0
var _goal := 0.0
var _t := 0.0
var _tap := false
var _op := 0.0  # krycie pasa
var _closing := false
var _heard := 0  # ile pociągnięć już słychać


func _init() -> void:
	name = "Pointer"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat.shader = SHADER
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.color = Color(Pal.VOID_DEEP, 0.0)
	_dim.material = _mat
	_add(_dim)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow = Control.new()
	_glow.name = "Glow"
	_glow.material = add
	_glow.draw.connect(_draw_on.bind(false))
	_add(_glow)
	_ink = Control.new()
	_ink.name = "Ink"
	_ink.draw.connect(_draw_on.bind(true))
	_add(_ink)


func _add(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## `spots` – [{name, rect}] z targets.gd, `dim` – ile gaśnie reszta (DIM_*), `tap` – gracz ma w to kliknąć.
func show_on(spots: Array, dim: float, tap: bool) -> void:
	if spots.is_empty():
		clear()
		return
	var names: Array[String] = []
	var list: Array[Rect2] = []
	for s: Dictionary in spots.slice(0, MAX):
		names.append(str(s["name"]))
		list.append(s["rect"])
	if tap:  # to, w co gracz ma kliknąć, jest pierwsze w danych – zakreślacz kończy na nim
		names.reverse()
		list.reverse()
	var jump := not list[0].grow(JUMP).intersects(rects[0]) if not rects.is_empty() else true
	if names != _names or jump or not visible or _closing or tap != _tap:
		_t = 0.0
		_heard = 0
		_op = 1.0
		_closing = false
		rects = list
	_names = names
	_tap = tap
	visible = true
	_goal = dim
	_track(list)


## Czynność zrobiona albo DALEJ: pas wsiąka.
func finish() -> void:
	_closing = true
	_goal = 0.0


## `now` – ekran się zmienił, bez gaśnięcia.
func clear(now := false) -> void:
	if not visible:
		return
	finish()
	if now or Settings.reduce_motion:
		_gone()


## Inna czynność niż trzeba: zakreśla jeszcze raz.
func nudge() -> void:
	if visible and not _closing:
		_t = 0.0
		_heard = 0


## Pas gotowy (testy, sonda).
func settled() -> bool:
	return visible and not _closing and _t >= _length()


## Ile pasów widać (0…1 całości).
func progress() -> float:
	return clampf(_t / _length(), 0.0, 1.0) if visible and not _closing else 0.0


func _gone() -> void:
	visible = false
	rects = []
	_names = []
	_a = 0.0
	_op = 0.0


func _track(list: Array[Rect2]) -> void:
	if list.size() != rects.size() or Settings.reduce_motion:
		rects = list
		return
	var k := minf(1.0, FOLLOW * 0.1)
	for i in list.size():
		var far := list[i].get_center().distance_to(rects[i].get_center()) > 4.0
		rects[i] = Rect2(rects[i].position.lerp(list[i].position, k), rects[i].size.lerp(list[i].size, k)) \
			if far else list[i]


func _process(delta: float) -> void:
	if not visible:
		return
	var still := Settings.reduce_motion
	_t = 99.0 if still else _t + delta
	_a = _goal if still else move_toward(_a, _goal, delta / FADE_S * DIM_STOP)
	_dim.color.a = _a
	if _closing:
		_op = maxf(0.0, _op - delta / OUT_S)
		if _op <= 0.0 and _a <= 0.0:
			_gone()
			return
	_light()
	_glow.queue_redraw()
	_ink.queue_redraw()


func _light() -> void:
	var v := PackedVector4Array()
	for r in rects:
		var half := r.size * 0.5 * LIGHT + Vector2.ONE * 18.0
		var c := r.get_center()
		v.append(Vector4(c.x, c.y, half.x, half.y))
	v.resize(MAX)
	_mat.set_shader_parameter(&"spots", v)
	_mat.set_shader_parameter(&"spot_count", rects.size())
	_mat.set_shader_parameter(&"rect_size", size)


# --- pociągnięcia --------------------------------------------------------------------------------------------------

static func big(r: Rect2) -> bool:
	return minf(r.size.x, r.size.y) > BIG


## Pociągnięcia na jeden cel: [{points, width}] – pasy tam i z powrotem wzdłuż dłuższego boku albo jedna pętla.
static func strokes(r: Rect2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if big(r):
		return [{"points": _loop(r), "width": RING_W}]
	var box := r.grow(PAD)
	var tall := box.size.y > box.size.x * 1.25
	var length := box.size.y if tall else box.size.x
	var across := box.size.x if tall else box.size.y
	var n := ceili(across / TIP)
	var w := across / n + (LAP if n > 1 else 0.0)
	for i in n:
		var off := (i + 0.5) * across / n
		var a := Vector2(off, 0.0) if tall else Vector2(0.0, off)
		var b := a + (Vector2(0.0, length) if tall else Vector2(length, 0.0))
		var pts := _even(PackedVector2Array([box.position + a, box.position + b]))
		if i % 2 == 1:
			pts.reverse()
		out.append({"points": pts, "width": w})
	return out


## Zaokrąglony prostokąt od lewego górnego rogu; koniec zachodzi na początek trochę niżej.
static func _loop(r: Rect2) -> PackedVector2Array:
	var box := r.grow(RING_PAD)
	var pts := PackedVector2Array([box.position + Vector2(RING_R, -4.0)])
	for c: Array in [[Vector2(1, 0), -PI * 0.5], [Vector2(1, 1), 0.0], [Vector2(0, 1), PI * 0.5], [Vector2(0, 0), PI]]:
		var mid: Vector2 = box.position + box.size * c[0] + (Vector2.ONE - 2.0 * (c[0] as Vector2)) * RING_R
		for k in 7:
			pts.append(mid + Vector2.from_angle(float(c[1]) + PI * 0.5 * k / 6.0) * RING_R)
	pts.append(box.position + Vector2(RING_R + OVER, 3.0))
	return _even(pts)


## Punkty co STEP px.
static func _even(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([pts[0]])
	for i in pts.size() - 1:
		var n := maxi(1, roundi(pts[i].distance_to(pts[i + 1]) / STEP))
		for k in n:
			out.append(pts[i].lerp(pts[i + 1], float(k + 1) / n))
	return out


static func _time(s: Dictionary) -> float:
	return clampf((s["points"] as PackedVector2Array).size() * STEP / SPEED, STROKE_S.x, STROKE_S.y)


func _length() -> float:
	var t := WAIT_S
	for r in rects:
		for s in strokes(r):
			t += _time(s) + HOP_S
	return t


func _draw_on(paper: bool) -> void:
	var at := WAIT_S
	var nr := 0
	var pulse := 1.0
	if _tap and not _closing and not Settings.reduce_motion and _t > _length():
		pulse = 1.0 - PULSE * (0.5 - 0.5 * cos((_t - _length()) / PULSE_S * TAU))
	for i in rects.size():
		var on_paper := _names[i] in PAPER
		var around := big(rects[i])
		var alpha := A_RING if around else (A_PAPER if on_paper else A_GLOW)
		for s in strokes(rects[i]):
			var k := clampf((_t - at) / _time(s), 0.0, 1.0)
			at += _time(s) + HOP_S
			nr += 1
			if k <= 0.0:
				continue
			if nr > _heard:
				_heard = nr
				if not _closing:
					AudioHub.play(SOUND)
			if (on_paper or around) == paper:
				_swipe(_ink if paper else _glow, s, 1.0 - (1.0 - k) * (1.0 - k), alpha * _op * pulse, nr)


## Jeden pas do ułamka `k`: ścięte końce, nierówne brzegi, ciemniejsze krawędzie i smugi filcu.
func _swipe(on: Control, s: Dictionary, k: float, alpha: float, nr: int) -> void:
	var pts: PackedVector2Array = s["points"]
	var f := k * (pts.size() - 1)
	var line := pts.slice(0, int(f) + 1)
	if f > floorf(f):
		line.append(pts[int(f)].lerp(pts[int(f) + 1], f - floorf(f)))
	if line.size() < 2 or line[0].distance_to(line[-1]) < 2.0 and line.size() < 4:
		return
	var w: float = s["width"]
	var up := PackedVector2Array()
	var low := PackedVector2Array()
	for i in line.size():
		var dir := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var side := dir.orthogonal()
		var cut := dir * w * SLANT * 0.5 if i == 0 or i == line.size() - 1 else Vector2.ZERO
		up.append(line[i] + side * (w * 0.5 + _shake(i, nr)) + cut)
		low.append(line[i] - side * (w * 0.5 + _shake(i + 57, nr)) - cut)
	var ink := Color(Pal.ALARM, alpha)
	for i in line.size() - 1:  # czworokąty: pętla nie jest prostym wielokątem
		on.draw_primitive(PackedVector2Array([up[i], up[i + 1], low[i + 1], low[i]]),
			PackedColorArray([ink, ink, ink, ink]), PackedVector2Array())
	var edge := Color(Pal.ALARM, alpha * 0.45)
	on.draw_polyline(up, edge, 2.5, true)
	on.draw_polyline(low, edge, 2.5, true)
	for j in STREAKS:
		var q := (j + 0.7 + 0.4 * sin(nr * 3.1 + j * 2.3)) / (STREAKS + 0.6)
		var mark := PackedVector2Array()
		for i in line.size():
			mark.append(up[i].lerp(low[i], q))
		on.draw_polyline(mark, Color(Pal.ALARM, alpha * 0.22), w * 0.07, true)


static func _shake(i: int, nr: int) -> float:
	return (sin(i * 0.9 + nr * 4.7) + 0.6 * sin(i * 2.3 + nr * 1.9)) * WOBBLE * 0.6
