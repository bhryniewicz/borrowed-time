# Wskazanie elementu gry (26.12.2026): dłoń pani z Kadr obrysowuje go tuszem i stuka palcem, a reszta ekranu miękko
# gaśnie. Zamiast ramek: pętla pędzla (`tut_point_a_ring*`) dobrana do proporcji celu.
# Nie łapie myszy – klik trafia w prawdziwy przycisk. „Ogranicz ruch”: obrys gotowy, ręka stoi.
extends Control

const ART := preload("res://scripts/ui/tutorial/tut_art.gd")
const HAND := preload("res://scripts/ui/tutorial/hr_hand.gd")
const SHADER := preload("res://shaders/tutorial_vignette.gdshader")
const RINGS: Array[StringName] = [&"tut_point_a_ring_s", &"tut_point_a_ring", &"tut_point_a_ring_t",
	&"tut_point_a_ring_w"]
const MAX := 4  # MAX_SPOTS shadera
const DIM_STOP := 0.5  # zegar stoi
const DIM_RUN := 0.14  # gra idzie dalej – ma być widoczna
const FADE_S := 0.25
const IN_S := 0.35
const DRAW_S := 0.5
const SETTLE_S := 0.15
const REST_S := 1.1  # potem ręka się chowa, jeśli zasłania
const OUT_S := 0.25
const INK_OUT_S := 0.2
const FOLLOW := 14.0  # jak szybko pętla dogania ruchomy cel
const JUMP := 200.0  # dalej to już inny cel – obrys od nowa
const TOUCH := 3.0  # od obrysu do palca
const LIGHT := 1.35  # plama światła względem obrysu
## Kąt ręki (stopnie, 0 = łokieć w prawo, 90 = w dół) dla celów z panelu; w polu gry liczy go _aim.
const ANGLES := {"lever": 92.0, "reels": 32.0, "clock": 38.0, "currencies": 40.0, "tab_machines": 24.0,
	"tab_alembic": 28.0, "shop_exit": 24.0, "stakes": 40.0, "chambers": 24.0}
const FIELD_ANGLE := -14.0  # ręka z góry: na dole pola leży notatka
const TIGHT_ANGLE := 62.0  # przy samej krawędzi pola ręka idzie z dołu
const TIGHT := 260.0
const TOP_ANGLE := 34.0  # cel przy górnej krawędzi: ręka idzie z dołu
const TOP_Y := 140.0
## Te cele ręka zasłania, więc po obrysowaniu znika.
const LOOK: Array[String] = ["reels", "chambers", "stakes", "floor", "wall", "route"]
const SOUND := "papyrus_line"

var rects: Array[Rect2] = []  # wskazane teraz
var hand: Control
var _names: Array[String] = []
var _dim: ColorRect
var _mat := ShaderMaterial.new()
var _marks: Control
var _clip: Control
var _a := 0.0
var _goal := 0.0
var _t := 0.0
var _tap := false
var _paper := false
var _ink := 0.0  # krycie obrysu
var _closing := false
var _away := 0.0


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
	add_child(_dim)
	_marks = Control.new()
	_marks.name = "Ink"
	_marks.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_marks.draw.connect(_draw_ink)
	add_child(_marks)
	_clip = Control.new()
	_clip.name = "Field"
	_clip.clip_contents = true
	add_child(_clip)
	for c: Control in [_dim, _marks, _clip]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand = HAND.new()
	_clip.add_child(hand)


## `spots` – [{name, rect}] z targets.gd, `tap` – gracz ma w to kliknąć, `field` – pole gry bez panelu.
func show_on(spots: Array, stops: bool, tap: bool, field: Rect2) -> void:
	if spots.is_empty():
		clear()
		return
	var names: Array[String] = []
	var list: Array[Rect2] = []
	for s: Dictionary in spots.slice(0, MAX):
		names.append(str(s["name"]))
		list.append(s["rect"])
	var jump := not list[0].grow(JUMP).intersects(rects[0]) if not rects.is_empty() else true
	if names != _names or jump or not visible or _closing or tap != _tap:
		_t = 0.0
		_away = 0.0
		_ink = 1.0
		_closing = false
		rects = list
		hand.tapping = false
	_names = names
	_tap = tap
	_paper = names[0] == "permits"
	visible = true
	_goal = DIM_STOP if stops else DIM_RUN
	_track(list)
	_aim(field)


## Czynność zrobiona albo DALEJ: obrys wsiąka, ręka się chowa.
func finish() -> void:
	_closing = true
	_goal = 0.0


func clear() -> void:
	if not visible:
		return
	finish()
	if Settings.reduce_motion:
		_gone()


func nudge() -> void:
	hand.nudge()


## Obrys gotowy i ręka stoi przy celu (testy, sonda).
func settled() -> bool:
	return visible and not _closing and _t >= IN_S + DRAW_S + SETTLE_S


func _gone() -> void:
	visible = false
	rects = []
	_names = []
	_a = 0.0
	_ink = 0.0
	hand.out = 0.0


func _track(list: Array[Rect2]) -> void:
	if list.size() != rects.size() or Settings.reduce_motion:
		rects = list
		return
	var k := minf(1.0, FOLLOW * 0.1)
	for i in list.size():
		var far := list[i].get_center().distance_to(rects[i].get_center()) > 4.0
		rects[i] = Rect2(rects[i].position.lerp(list[i].position, k), rects[i].size.lerp(list[i].size, k)) \
			if far else list[i]


func _aim(field: Rect2) -> void:
	var c := rects[0].get_center()
	var inside := c.x < field.end.x
	var key := "tab_machines" if not inside and _names[0] == "plaque" else _names[0]
	_clip.set_deferred(&"size", Vector2(field.end.x if inside else size.x, size.y))
	if not inside:
		hand.angle = deg_to_rad(float(ANGLES.get(key, 30.0)))
		return
	var slope := deg_to_rad(TOP_ANGLE if c.y < TOP_Y else FIELD_ANGLE)
	var from_left := c.x - field.position.x < field.end.x - c.x
	hand.angle = PI - slope if from_left else slope
	if minf(rects[0].position.x - field.position.x, field.end.x - rects[0].end.x) < TIGHT and c.y > TOP_Y:
		hand.angle = deg_to_rad(TIGHT_ANGLE if from_left else 180.0 - TIGHT_ANGLE)


func _process(delta: float) -> void:
	if not visible:
		return
	var still := Settings.reduce_motion
	_t = 99.0 if still else _t + delta
	_a = _goal if still else move_toward(_a, _goal, delta / FADE_S * DIM_STOP)
	_dim.color.a = _a
	if _closing:
		_ink = maxf(0.0, _ink - delta / INK_OUT_S)
		hand.out = maxf(0.0, hand.out - delta / OUT_S)
		if _ink <= 0.0 and hand.out <= 0.0 and _a <= 0.0:
			_gone()
	else:
		_move_hand(delta)
	hand.advance(delta)
	_light()
	_marks.queue_redraw()


## Wjazd → palec za kreską → przy celu; przy celach do oglądania ręka po chwili wraca za krawędź.
func _move_hand(delta: float) -> void:
	var fit := _fit(rects[0])
	var rest := _touch(fit)
	if _t < IN_S:
		var k := _t / IN_S
		hand.out = 1.0 - pow(1.0 - k, 3.0)
		hand.tip = _nib(fit, 0.0)
		return
	if _t - delta < IN_S and not Settings.reduce_motion:
		AudioHub.play(SOUND)
	hand.out = 1.0
	var d := _t - IN_S
	if d < DRAW_S:
		hand.tip = _nib(fit, d / DRAW_S)
		return
	hand.tip = _nib(fit, 1.0).lerp(rest, minf(1.0, (d - DRAW_S) / SETTLE_S))
	hand.tapping = _tap and d >= DRAW_S + SETTLE_S
	if not _tap and _names[0] in LOOK:
		_away = 1.0 if Settings.reduce_motion else clampf((d - DRAW_S - REST_S) / OUT_S, 0.0, 1.0)
		hand.out = 1.0 - _away


## Pętla dobrana do celu: [grafika, prostokąt całej klatki na ekranie, skala].
static func _fit(r: Rect2) -> Array:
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
	var pts: Array = UiAssets.entry(fit[0])["nib"]
	var f := clampf(u, 0.0, 1.0) * (pts.size() - 1)
	var a := ART.vec(pts[int(f)])
	var b := ART.vec(pts[mini(int(f) + 1, pts.size() - 1)])
	return (fit[1] as Rect2).position + a.lerp(b, f - floorf(f)) * (fit[2] as Vector2)


## Miejsce palca: na obrysie od strony ręki, tuż za kreską.
func _touch(fit: Array) -> Vector2:
	var dir := Vector2.from_angle(hand.angle)
	var c := ART.rect(UiAssets.entry(fit[0])["clear_rect"])
	var half := c.size * (fit[2] as Vector2) * 0.5 + Vector2.ONE * 16.0
	var reach := 1.0 / sqrt(pow(dir.x / half.x, 2.0) + pow(dir.y / half.y, 2.0))
	return rects[0].get_center() + dir * (reach + TOUCH)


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


## Drugi obrys rusza, gdy pierwszy jest gotowy.
func _draw_ink() -> void:
	for i in rects.size():
		var fit := _fit(rects[i])
		var n := int(UiAssets.entry(fit[0])["frames"])
		var u := (_t - IN_S) / DRAW_S - i
		if u < 0.0:
			continue
		var col := Pal.BLOOD if _paper else Color.WHITE
		_marks.draw_texture_rect(ART.cell(fit[0], mini(n - 1, int(u * n))), fit[1], false, Color(col, _ink))
