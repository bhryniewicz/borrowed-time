# Wskazanie elementu gry (27.12.2026): flamaster (tut_marker.gd) wylatuje z okienka prowadzącej i obrysowuje element
# czerwoną pętlą (`tut_point_a_ring*`, dobraną do proporcji celu; duże druki – kreską liczoną z tej samej ścieżki),
# a reszta ekranu miękko gaśnie. Gdy gracz ma w cel kliknąć, flamaster zostaje przy pętli i stuka; po samym pokazaniu
# wraca do prowadzącej.
# Nie łapie myszy – klik trafia w prawdziwy przycisk. „Ogranicz ruch”: pętla gotowa, flamaster stoi przy niej.
extends Control

const ART := preload("res://scripts/ui/tutorial/tut_art.gd")
const PEN := preload("res://scripts/ui/tutorial/tut_marker.gd")
const SHADER := preload("res://shaders/tutorial_vignette.gdshader")
const RING := preload("res://shaders/tutorial_ring.gdshader")
const RINGS: Array[StringName] = [&"tut_point_a_ring_s", &"tut_point_a_ring", &"tut_point_a_ring_t",
	&"tut_point_a_ring_w"]
const MAX := 4  # MAX_SPOTS shadera
const DIM_STOP := 0.5  # zegar stoi
const DIM_RUN := 0.14  # gra idzie dalej – ma być widoczna
const FADE_S := 0.25
const FLY_S := 0.4
const DRAW_S := 0.85  # jedna pętla
const HOP_S := 0.22  # do następnej pętli
const SETTLE_S := 0.15
const REST_S := 0.6  # potem wraca, jeśli nie ma w co klikać
const BACK_S := 0.4
const INK_OUT_S := 0.2
const FOLLOW := 14.0  # jak szybko pętla dogania ruchomy cel
const JUMP := 200.0  # dalej to już inny cel – obrys od nowa
const TOUCH := 6.0  # od obrysu do filcu
const LIGHT := 1.35  # plama światła względem obrysu
const SWAY := 0.13  # kołysanie przy rysowaniu (rad)
const SOUND := "papyrus_line"
const BIG := Vector2(300, 480)  # od tylu px pętla z grafiki byłaby za gruba i rozmyta
const BIG_RING := &"tut_point_a_ring_t"
const BIG_PAD := 7.0  # sąsiednie druki dzieli 48 px
const BIG_POW := 0.3  # elipsa → zaokrąglony prostokąt
const BIG_W := 8.0
const BIG_STEPS := 110
const BIG_PRESS := [Vector2(0, 0.6), Vector2(0.06, 1.0), Vector2(0.5, 0.82), Vector2(0.85, 1.0), Vector2(1, 0.55)]

static var _loops := {}  # cel → kreska

var rects: Array[Rect2] = []  # wskazane teraz
var pen: Control
var home := []  # [koniec filcu, kąt] w okienku prowadzącej; pusta = okienka nie widać
var avoid: Array[Rect2] = []  # druk i okienko – flamaster kładzie się obok
var _names: Array[String] = []
var _dim: ColorRect
var _mat := ShaderMaterial.new()
var _rings: Array[TextureRect] = []
var _lines: Array[Line2D] = []  # pętle dużych celów
var _a := 0.0
var _goal := 0.0
var _t := 0.0
var _tap := false
var _ink := 0.0  # krycie obrysu
var _closing := false
var _angle := 0.0
var _from := []  # skąd leci flamaster
var _back := -1.0  # czas powrotu, −1 = nie wraca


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
	pen = PEN.new()
	pen.z_index = 1  # nad drukiem
	add_child(pen)


## `spots` – [{name, rect}] z targets.gd, `dim` – ile gaśnie reszta (DIM_*), `tap` – gracz ma w to kliknąć,
## `field` – gdzie flamaster może leżeć.
func show_on(spots: Array, dim: float, tap: bool, field: Rect2) -> void:
	if spots.is_empty():
		clear()
		return
	var names: Array[String] = []
	var list: Array[Rect2] = []
	for s: Dictionary in spots.slice(0, MAX):
		names.append(str(s["name"]))
		list.append(s["rect"])
	if tap:  # to, w co gracz ma kliknąć, jest pierwsze w danych – flamaster kończy i zostaje przy nim
		names.reverse()
		list.reverse()
	var jump := not list[0].grow(JUMP).intersects(rects[0]) if not rects.is_empty() else true
	if names != _names or jump or not visible or _closing or tap != _tap:
		_t = 0.0
		_ink = 1.0
		_closing = false
		_back = -1.0
		rects = list
		pen.tapping = false
		_from = [pen.tip, pen.angle] if pen.out > 0.0 else home
		_angle = _pick_angle(field)
	_names = names
	_tap = tap
	visible = true
	_goal = dim
	_track(list)


## Czynność zrobiona albo DALEJ: obrys wsiąka, flamaster wraca.
func finish() -> void:
	if not _closing and pen.out > 0.0 and _back < 0.0:
		_go_back()
	_closing = true
	_goal = 0.0


## `now` – ekran się zmienił, bez powrotu.
func clear(now := false) -> void:
	if not visible:
		return
	finish()
	if now or Settings.reduce_motion:
		_gone()


func nudge() -> void:
	pen.nudge()


## Obrys gotowy i flamaster stoi przy celu (testy, sonda).
func settled() -> bool:
	return visible and not _closing and _t >= FLY_S + _draw_len() + SETTLE_S


func _gone() -> void:
	visible = false
	rects = []
	_names = []
	_a = 0.0
	_ink = 0.0
	_back = -1.0
	pen.out = 0.0


func _track(list: Array[Rect2]) -> void:
	if list.size() != rects.size() or Settings.reduce_motion:
		rects = list
		return
	var k := minf(1.0, FOLLOW * 0.1)
	for i in list.size():
		var far := list[i].get_center().distance_to(rects[i].get_center()) > 4.0
		rects[i] = Rect2(rects[i].position.lerp(list[i].position, k), rects[i].size.lerp(list[i].size, k)) \
			if far else list[i]


## Kąt, przy którym flamaster najmniej zasłania: druk, inne cele, panel; najchętniej w prawo i w dół jak w dłoni.
func _pick_angle(field: Rect2) -> float:
	var best := INF
	var out := 0.0
	var fit := _fit(rects[-1])
	for deg in range(-60, 241, 15):
		var a := deg_to_rad(deg)
		var at := _touch(fit, a)
		var cost := absf(deg - 50.0) * 0.012 + (1.0 if deg < 0 or deg > 180 else 0.0)
		cost += 0.8 if absf(sin(a)) < 0.2 else 0.0  # w dłoni trzyma się go skosem
		for k in range(1, 7):
			var p := at + Vector2.from_angle(a) * PEN.LENGTH * k / 6.0
			if not get_viewport_rect().has_point(p):
				cost += 1.5
			if not field.has_point(p):
				cost += 0.7
			for r in avoid + rects:
				if r.grow(24.0).has_point(p):
					cost += 2.0
		if cost < best:
			best = cost
			out = a
	return out


func _process(delta: float) -> void:
	if not visible:
		return
	var still := Settings.reduce_motion
	_t = 99.0 if still else _t + delta
	_a = _goal if still else move_toward(_a, _goal, delta / FADE_S * DIM_STOP)
	_dim.color.a = _a
	if _closing:
		_ink = maxf(0.0, _ink - delta / INK_OUT_S)
	if _back >= 0.0:
		_fly_back(delta)
	elif not _closing:
		_move_pen(delta)
	if _closing and _ink <= 0.0 and pen.out <= 0.0 and _a <= 0.0:
		_gone()
	pen.advance(delta)
	_light()
	_draw_rings()


func _draw_len() -> float:
	return DRAW_S * rects.size() + HOP_S * (rects.size() - 1)


## Ile z pętli `i` już narysowane (0…1); miękki start i koniec.
func _done(i: int) -> float:
	return smoothstep(0.0, 1.0, clampf((_t - FLY_S - i * (DRAW_S + HOP_S)) / DRAW_S, 0.0, 1.0)) * 0.6 \
		+ clampf((_t - FLY_S - i * (DRAW_S + HOP_S)) / DRAW_S, 0.0, 1.0) * 0.4


## Dolot → filc po kresce (kolejne pętle) → przy ostatnim celu; bez czynności po chwili z powrotem.
func _move_pen(delta: float) -> void:
	pen.out = 1.0
	var d := _t - FLY_S
	if d < 0.0:
		var goal := _nib(_fit(rects[0]), 0.0)
		var from: Array = _from if not _from.is_empty() else [goal + Vector2.from_angle(_angle) * 500.0, _angle]
		_fly(from, [goal, _angle], _t / FLY_S)
		return
	pen.lift = 0.0
	pen.angle = _angle
	var i := mini(int(d / (DRAW_S + HOP_S)), rects.size() - 1)
	if d < _draw_len():
		var u := d - i * (DRAW_S + HOP_S)
		if u < DRAW_S:
			if u - delta < 0.0:
				AudioHub.play(SOUND)
			var part := _done(i)
			pen.tip = _nib(_fit(rects[i]), part)
			pen.angle = _angle + SWAY * sin(part * TAU) * minf(1.0, u / 0.1)
		else:
			var k := (u - DRAW_S) / HOP_S
			pen.lift = sin(k * PI)
			pen.tip = _nib(_fit(rects[i]), 1.0).lerp(_nib(_fit(rects[i + 1]), 0.0), smoothstep(0.0, 1.0, k))
		return
	d -= _draw_len()
	var fit := _fit(rects[-1])
	pen.tip = _nib(fit, 1.0).lerp(_touch(fit, _angle), smoothstep(0.0, 1.0, minf(1.0, d / SETTLE_S)))
	pen.tapping = _tap and d >= SETTLE_S
	if not _tap and d >= SETTLE_S + REST_S and not Settings.reduce_motion:
		_go_back()


func _fly(from: Array, to: Array, k: float) -> void:
	var e := smoothstep(0.0, 1.0, clampf(k, 0.0, 1.0))
	pen.lift = sin(e * PI)
	pen.tip = (from[0] as Vector2).lerp(to[0], e) - Vector2(0, 40.0 * pen.lift)
	pen.angle = lerpf(float(from[1]), float(to[1]), e)


func _go_back() -> void:
	_back = BACK_S if Settings.reduce_motion else 0.0
	_from = [pen.tip, pen.angle]
	pen.tapping = false


## Do prowadzącej, a gdy jej nie widać – za kraniec; po drodze gaśnie.
func _fly_back(delta: float) -> void:
	_back += delta
	var k := _back / BACK_S
	_fly(_from, home if not home.is_empty() else [_from[0] + Vector2.from_angle(_from[1]) * 260.0, _from[1]], k)
	pen.out = 1.0 - smoothstep(0.55, 1.0, k)


static func _big(r: Rect2) -> bool:
	return r.size.x > BIG.x and r.size.y > BIG.y


## Kreska dookoła dużego druku: ścieżka wysokiej pętli rozepchnięta do rogów, stałej grubości, punkty co równo.
static func _loop(r: Rect2) -> PackedVector2Array:
	if _loops.has(r):
		return _loops[r]
	if _loops.size() >= MAX * 2:
		_loops.clear()
	var c := Curve2D.new()
	var pts: Array = UiAssets.entry(BIG_RING)["path"]
	var box := Rect2(ART.vec(pts[0]), Vector2.ZERO)
	for p: Array in pts:
		box = box.expand(ART.vec(p))
	var half := r.size * 0.5 + Vector2.ONE * BIG_PAD
	for p: Array in pts:
		var u := (ART.vec(p) - box.get_center()) / (box.size * 0.5)
		c.add_point(r.get_center() + half * Vector2(signf(u.x) * pow(absf(u.x), BIG_POW),
			signf(u.y) * pow(absf(u.y), BIG_POW)))
	var out := PackedVector2Array()
	for i in BIG_STEPS + 1:
		var at := Vector2.ZERO  # średnia z sąsiedztwa wygładza załamania
		for k: float in [-1.5, -0.5, 0.5, 1.5]:
			at += c.sample_baked(clampf((i + k) / BIG_STEPS, 0.0, 1.0) * c.get_baked_length())
		out.append(at / 4.0)
	_loops[r] = out
	return out


## Pętla dobrana do celu: [grafika, prostokąt całej klatki na ekranie, skala]; duży cel – [&"", cel, 1].
static func _fit(r: Rect2) -> Array:
	if _big(r):
		return [&"", r, Vector2.ONE]
	var best := INF
	var out: Array = []
	for id in RINGS:
		var c := ART.rect(UiAssets.entry(id)["clear_rect"])
		var k := r.size / c.size
		k = Vector2(maxf(k.x, k.y * 0.6), maxf(k.y, k.x * 0.6))  # bez zgniecionej kreski
		var cost := absf(log(k.x / k.y)) * 2.0 + absf(log(maxf(k.x, k.y)))
		if cost < best:
			best = cost
			out = [id, Rect2(r.get_center() - c.get_center() * k, ART.frame_px(id) * k), k]
	return out


static func _nib(fit: Array, u: float) -> Vector2:
	if fit[0] == &"":
		return _upto(_loop(fit[1]), u)[-1]
	var pts: Array = UiAssets.entry(fit[0])["path"]
	var f := clampf(u, 0.0, 1.0) * (pts.size() - 1)
	var a := ART.vec(pts[int(f)])
	var b := ART.vec(pts[mini(int(f) + 1, pts.size() - 1)])
	return (fit[1] as Rect2).position + a.lerp(b, f - floorf(f)) * (fit[2] as Vector2)


## Początek kreski do ułamka `u`.
static func _upto(pts: PackedVector2Array, u: float) -> PackedVector2Array:
	var f := clampf(u, 0.0, 1.0) * (pts.size() - 1)
	var out := pts.slice(0, int(f) + 1)
	if f > floorf(f):
		out.append(pts[int(f)].lerp(pts[int(f) + 1], f - floorf(f)))
	return out


## Miejsce filcu po obrysowaniu: tuż za kreską, od strony skuwki.
func _touch(fit: Array, a: float) -> Vector2:
	var dir := Vector2.from_angle(a)
	if fit[0] == &"":
		var box := (fit[1] as Rect2).size * 0.5 + Vector2.ONE * (BIG_PAD + BIG_W)
		return (fit[1] as Rect2).get_center() \
			+ dir * (minf(box.x / maxf(absf(dir.x), 0.01), box.y / maxf(absf(dir.y), 0.01)) + TOUCH)
	var c := ART.rect(UiAssets.entry(fit[0])["clear_rect"])
	var half := c.size * (fit[2] as Vector2) * 0.5 + Vector2.ONE * 16.0
	var reach := 1.0 / sqrt(pow(dir.x / half.x, 2.0) + pow(dir.y / half.y, 2.0))
	return rects[-1].get_center() + dir * (reach + TOUCH)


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


func _draw_rings() -> void:
	for i in MAX:
		var r := _rings[i]
		var part := _done(i) if i < rects.size() else 0.0
		var on := part > 0.0 and _ink > 0.0
		var big := on and _big(rects[i])
		_lines[i].visible = big
		r.visible = on and not big
		if big:
			_lines[i].points = _upto(_loop(rects[i]), part)
			_lines[i].default_color = Color(Pal.BLOOD, _ink)
		if not r.visible:
			continue
		var fit := _fit(rects[i])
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
		m.set_shader_parameter(&"ink", Color(Pal.BLOOD, _ink))
		r.position = (fit[1] as Rect2).position
		r.size = (fit[1] as Rect2).size
