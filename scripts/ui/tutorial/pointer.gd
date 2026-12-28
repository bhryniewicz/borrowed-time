# Zaznaczenia samouczka (29.12.2026): wskazany element obrysowuje cienkie kółko odręczne jaskrawą czerwienią
# (Pal.ALARM), rysowane stopniowo – pętla z grafiki `tut_point_a_ring*` dobranej do proporcji celu (widać tylko
# część już narysowaną: tutorial_ring.gdshader), a przy dużych celach (druki, bębny, komory) kreska
# stałej grubości z tej samej ścieżki. Kilka celów – kółka jedno po drugim. Reszta ekranu miękko gaśnie. Gdy gracz ma
# w cel kliknąć, kółko lekko pulsuje. Nie łapie myszy – klik trafia w prawdziwy przycisk. „Ogranicz ruch”: kółko od
# razu gotowe, bez pulsu.
extends Control

const ART := preload("res://scripts/ui/tutorial/tut_art.gd")
const SHADER := preload("res://shaders/tutorial_vignette.gdshader")
const RING := preload("res://shaders/tutorial_ring.gdshader")
const RINGS: Array[StringName] = [&"tut_point_a_ring_s", &"tut_point_a_ring", &"tut_point_a_ring_t",
	&"tut_point_a_ring_w"]
const MAX := 4  # MAX_SPOTS shadera
const DIM_STOP := 0.5  # zegar stoi
const DIM_RUN := 0.14  # gra idzie dalej – ma być widoczna
const FADE_S := 0.25
const WAIT_S := 0.12
const DRAW_S := 0.75  # jedno kółko
const HOP_S := 0.12  # do następnego
const OUT_S := 0.2
const FOLLOW := 14.0  # jak szybko kółko dogania ruchomy cel
const JUMP := 200.0  # dalej to już inny cel – od nowa
const LIGHT := 1.35  # plama światła względem celu
const SOUND := "papyrus_line"
const EDGE := 20.0  # tyle miejsca zostaje na kreskę przy krawędzi ekranu
const BIG := Vector2(240, 200)  # od tylu px kółko z grafiki byłoby za grube i rozmyte
const BIG_RING := &"tut_point_a_ring_t"
const SHEET_H := 480.0  # od tylu px to druk: kreska idzie brzegiem kartki, a sąsiednie druki dzieli 48 px
const BIG_PAD := Vector2(14, 7)  # zwykły cel, druk
const BIG_POW := Vector2(0.42, 0.22)  # elipsa → zaokrąglony prostokąt
const BIG_W := 8.0
const BIG_STEPS := 110
const BIG_PRESS := [Vector2(0, 0.6), Vector2(0.06, 1.0), Vector2(0.5, 0.82), Vector2(0.85, 1.0), Vector2(1, 0.55)]
const PULSE_S := 1.1
const PULSE := 0.25

static var _loops := {}  # cel → kreska

var rects: Array[Rect2] = []  # wskazane teraz
var _names: Array[String] = []
var _dim: ColorRect
var _mat := ShaderMaterial.new()
var _rings: Array[TextureRect] = []
var _lines: Array[Line2D] = []  # kółka dużych celów
var _a := 0.0
var _goal := 0.0
var _t := 0.0
var _tap := false
var _op := 0.0  # krycie kółka
var _closing := false
var _heard := 0  # ile kółek już słychać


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
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in MAX:
		var r := LevelPaper.art(null, Rect2())
		r.name = "Ring%d" % i
		var m := ShaderMaterial.new()
		m.shader = RING
		r.material = m
		r.visible = false
		add_child(r)
		_rings.append(r)
		var l := Line2D.new()
		l.name = "Line%d" % i
		l.width = BIG_W
		l.width_curve = Curve.new()  # nacisk ręki
		for p: Vector2 in BIG_PRESS:
			l.width_curve.add_point(p)
		l.antialiased = true
		l.joint_mode = Line2D.LINE_JOINT_ROUND
		l.begin_cap_mode = Line2D.LINE_CAP_ROUND
		l.end_cap_mode = Line2D.LINE_CAP_ROUND
		l.visible = false
		add_child(l)
		_lines.append(l)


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
	if tap:  # to, w co gracz ma kliknąć, jest pierwsze w danych – obrysowane na końcu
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


## Czynność zrobiona albo DALEJ: kółko wsiąka.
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


## Inna czynność niż trzeba: obrysowuje jeszcze raz.
func nudge() -> void:
	if visible and not _closing:
		_t = 0.0
		_heard = 0


## Kółka gotowe (testy, sonda).
func settled() -> bool:
	return visible and not _closing and _t >= _length()


## Ile już narysowane (0…1 całości).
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
	_draw_rings()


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


# --- kółka ---------------------------------------------------------------------------------------------------------

func _length() -> float:
	return WAIT_S + DRAW_S * rects.size() + HOP_S * maxi(0, rects.size() - 1)


## Ile z kółka `i` już narysowane (0…1); miękki start i koniec.
func _done(i: int) -> float:
	var u := clampf((_t - WAIT_S - i * (DRAW_S + HOP_S)) / DRAW_S, 0.0, 1.0)
	return smoothstep(0.0, 1.0, u) * 0.6 + u * 0.4


func _draw_rings() -> void:
	var a := _op
	if _tap and not _closing and not Settings.reduce_motion and _t > _length():
		a *= 1.0 - PULSE * (0.5 - 0.5 * cos((_t - _length()) / PULSE_S * TAU))
	var ink := Color(Pal.ALARM, a)
	for i in MAX:
		var part := _done(i) if i < rects.size() else 0.0
		var on := part > 0.0 and _op > 0.0
		if on and i >= _heard:
			_heard = i + 1
			if not _closing:
				AudioHub.play(SOUND)
		var at := _inside(rects[i]) if on else Rect2()
		_lines[i].visible = on and big(at)
		_rings[i].visible = on and not big(at)
		if _lines[i].visible:
			_lines[i].points = _upto(loop(at), part)
			_lines[i].default_color = ink
		elif on:
			_ring(_rings[i], at, part, ink)


## Cel przy krawędzi ekranu: kółko mieści się w obrazie.
func _inside(r: Rect2) -> Rect2:
	return r.intersection(Rect2(Vector2.ZERO, size).grow(-EDGE)) if size.x > EDGE * 2.0 else r


func _ring(r: TextureRect, at: Rect2, part: float, ink: Color) -> void:
	var fit := ring_for(at)
	var id: StringName = fit[0]
	var m := r.material as ShaderMaterial
	if r.get_meta(&"ring", &"") != id:
		r.set_meta(&"ring", id)
		var pts := PackedVector2Array()
		for p: Array in UiAssets.entry(id)["path"]:
			pts.append(ART.vec(p))
		r.texture = ART.cell(id, int(UiAssets.entry(id)["frames"]) - 1)
		m.set_shader_parameter(&"path", pts)
		m.set_shader_parameter(&"cell", ART.frame_px(id))
		m.set_shader_parameter(&"frames", float(UiAssets.entry(id)["frames"]))
	m.set_shader_parameter(&"done", part)
	m.set_shader_parameter(&"ink", ink)
	r.position = (fit[1] as Rect2).position
	r.size = (fit[1] as Rect2).size


static func big(r: Rect2) -> bool:
	return r.size.x > BIG.x and r.size.y > BIG.y


## Kółko dobrane do celu: [grafika, prostokąt całej klatki na ekranie].
static func ring_for(r: Rect2) -> Array:
	var best := INF
	var out: Array = []
	for id in RINGS:
		var c := ART.rect(UiAssets.entry(id)["clear_rect"])
		var k := r.size / c.size
		k = Vector2(maxf(k.x, k.y * 0.6), maxf(k.y, k.x * 0.6))  # bez zgniecionej kreski
		var cost := absf(log(k.x / k.y)) * 2.0 + absf(log(maxf(k.x, k.y)))
		if cost < best:
			best = cost
			out = [id, Rect2(r.get_center() - c.get_center() * k, ART.frame_px(id) * k)]
	return out


## Kreska dookoła dużego celu: ścieżka wysokiego kółka rozepchnięta do rogów, stałej grubości, punkty co równo.
static func loop(r: Rect2) -> PackedVector2Array:
	if _loops.has(r):
		return _loops[r]
	if _loops.size() >= MAX * 2:
		_loops.clear()
	var c := Curve2D.new()
	var pts: Array = UiAssets.entry(BIG_RING)["path"]
	var box := Rect2(ART.vec(pts[0]), Vector2.ZERO)
	for p: Array in pts:
		box = box.expand(ART.vec(p))
	var sheet := r.size.y > SHEET_H
	var half := r.size * 0.5 + Vector2.ONE * (BIG_PAD.y if sheet else BIG_PAD.x)
	var soft := BIG_POW.y if sheet else BIG_POW.x
	for p: Array in pts:
		var u := (ART.vec(p) - box.get_center()) / (box.size * 0.5)
		c.add_point(r.get_center() + half * Vector2(signf(u.x) * pow(absf(u.x), soft),
			signf(u.y) * pow(absf(u.y), soft)))
	var out := PackedVector2Array()
	for i in BIG_STEPS + 1:
		var at := Vector2.ZERO  # średnia z sąsiedztwa wygładza załamania
		for k: float in [-1.5, -0.5, 0.5, 1.5]:
			at += c.sample_baked(clampf((i + k) / BIG_STEPS, 0.0, 1.0) * c.get_baked_length())
		out.append(at / 4.0)
	_loops[r] = out
	return out


## Początek kreski do ułamka `u`.
static func _upto(pts: PackedVector2Array, u: float) -> PackedVector2Array:
	var f := clampf(u, 0.0, 1.0) * (pts.size() - 1)
	var out := pts.slice(0, int(f) + 1)
	if f > floorf(f):
		out.append(pts[int(f)].lerp(pts[int(f) + 1], f - floorf(f)))
	return out
