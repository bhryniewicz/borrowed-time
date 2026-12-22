# LevelEnterStamp – wejście do poziomu (uwagi autora 22.12.2026): bez osobnej kartki. Kliknięty druk (LevelOrderForm,
# ten sam węzeł) wychodzi naprzód – na środek, lekko powiększony; reszta ekranu ciemnieje, a sąsiednie druki rozsuwają
# się na boki. Stempel spada i UDERZA w pole pieczęci druku (zatrzymanie HIT_STOP, wstrząs, krótkie krople tuszu),
# odcisk zostaje, chwila pauzy i pełna czerń (~1,7 s) → `finished`. Wołający podmienia scenę pod czernią i woła
# `reveal()`. Poziom już zaliczony ma w polu pieczęć: ta blaknie, a świeży odcisk siada na niej na ukos.
# Pod pełną czernią, przed `finished`, druki wracają na swoje miejsca bez śladu – odmowa startu niczego nie zostawia.
# Samodzielna nakładka (CanvasLayer) – dodaj do węzła, który przeżyje podmianę sceny (np. get_tree().root).
#
# API:  var s := LevelEnterStamp.new(); root.add_child(s)
#       s.play(form, forms)      # druk i wszystkie druki ekranu
#       await s.finished; …podmiana sceny…; s.reveal()       # po rozjaśnieniu `revealed` i queue_free()
# Dźwięk: hak `stamp_hit` (chwila uderzenia) – komponent sam niczego nie gra.
# „Ogranicz ruch”: druk nie rusza się z miejsca, odcisk jest od razu, potem przejście; zostają tylko przyciemnienia.
# Grafika robocza: art/v3/gen_undevil_stamp.py. Bez GameAPI.
class_name LevelEnterStamp
extends CanvasLayer

signal stamp_hit
signal finished
signal revealed

const LAYER := 120
const FRONT_S := 1.2                # powiększenie druku na przodzie
const ASIDE := 46.0                 # o tyle rozsuwają się pozostałe druki
const TOOL_S := 0.86                # stempel w chwili uderzenia
const TOOL_FROM_S := 2.4
const TOOL_DY := 34.0               # stopa stempla poniżej środka odcisku (widok lekko z góry)
const OVER_DEG := 9.0               # drugi odcisk: na ukos nad wyblakłą pieczęcią zaliczonego poziomu
const OVER_AT := Vector2(-10, 6)
const OLD_INK := 0.3
const DIM_A := 0.78
# oś czasu (s)
const DIM_S := 0.24
const FRONT_AT_S := 0.36  # druk staje na środku
const FALL_AT := 0.42
const HIT_AT := 0.62
const HIT_STOP := 0.08
const UP_AT := HIT_AT + HIT_STOP
const LIFT_S := 0.2
const REST_S := 0.4
const BLACK_S := 0.42
const REVEAL_S := 0.5
const FALL_SCALE := 3.4  # skala i przechył gestu – używa ich też znak w menu (MenuTitle)
const STAMP_ROT := -8.0
const FALL_DY := 620.0
const SHAKE: Array[Vector2] = [Vector2(0, 12), Vector2(-8, -7), Vector2(6, 5), Vector2(-4, 3), Vector2(2, -2),
	Vector2(-1, 1)]
const SHAKE_STEP := 0.028
const SHADE_RINGS := 7
const DROPS := 26
const DROP_LIFE := 0.42
const DROP_GRAV := 2600.0

var _root: Control
var _dim: ColorRect
var _form: LevelOrderForm
var _home: Node  # skąd druk wzięto i na którym miejscu leżał
var _home_index := 0
var _home_pos := Vector2.ZERO
var _from := Vector2.ZERO  # miejsce i skala druku na ekranie w chwili kliknięcia
var _from_s := Vector2.ONE
var _aside: Array = []  # [druk, x na miejscu, kierunek]
var _imprint: TextureRect
var _old: CanvasItem  # pieczęć zaliczonego poziomu
var _tool: TextureRect
var _fx: Control
var _black: ColorRect
var _t := 0.0
var _age := 0.0  # czas od `play()` (przy „Ogranicz ruch” oś `_t` zaczyna się dalej)
var _mode := &""  # play / black / reveal
var _hit := false
var _drops: Array = []  # [przesunięcie od środka odcisku, prędkość, bok, kolor]


func _init() -> void:
	name = "LevelEnterStamp"
	layer = LAYER
	visible = false
	set_process(false)


## `form` – kliknięty druk, `forms` – wszystkie druki na ekranie (pozostałe się rozsuwają).
func play(form: LevelOrderForm, forms: Array[LevelOrderForm]) -> void:
	_build()
	_take(form, forms)
	_t = UP_AT + LIFT_S if Settings.reduce_motion else 0.0
	_age = 0.0
	_hit = false
	_mode = &"play"
	visible = true
	set_process(true)
	_apply_play()


## Rozjaśnia z czerni i usuwa nakładkę (sygnał `revealed`).
func reveal() -> void:
	if _root == null or _mode == &"reveal":
		return
	_dim.visible = false
	_black.color.a = 1.0
	_t = 0.0
	_mode = &"reveal"
	set_process(true)


## Łączny czas od `play()` do pełnej czerni.
static func total_s() -> float:
	return UP_AT + LIFT_S + REST_S + BLACK_S


# --- budowa ---

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_dim = _full(Color(Pal.INK, 0.0))
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.draw.connect(_draw_fx)
	_root.add_child(_fx)
	_tool = LevelPaper.art(UiAssets.texture(&"undevil_stamp_tool", Vector2i(320, 440)), Rect2(0, 0, 320, 440))
	_tool.pivot_offset = Vector2(160, 416)
	_tool.visible = false
	_root.add_child(_tool)
	_black = _full(Color(Pal.INK, 0.0))
	_roll_drops()


## Zdejmuje druk z ekranu na nakładkę (nad przyciemnienie), w tym samym miejscu i skali; szykuje odcisk.
func _take(form: LevelOrderForm, forms: Array[LevelOrderForm]) -> void:
	_form = form
	_home = form.get_parent()
	_home_index = form.get_index()
	_home_pos = form.position
	var xf := form.get_global_transform_with_canvas()
	_from = xf.origin
	_from_s = xf.get_scale()
	_aside.clear()
	for f in forms:
		if f != form:
			_aside.append([f, f.position.x, signf(f.level - form.level)])
	_home.remove_child(form)
	_root.add_child(form)
	_root.move_child(form, _dim.get_index() + 1)
	form.mouse_filter = Control.MOUSE_FILTER_IGNORE
	form.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # powiększone napisy bez schodków
	_old = form.done_stamp()
	_imprint = form.add_imprint(OVER_AT if _old != null else Vector2.ZERO,
		OVER_DEG if _old != null else LevelOrderForm.STAMP_DEG)
	_imprint.visible = false


## Druki wracają na swoje miejsca, świeży odcisk znika.
func _give_back() -> void:
	if not is_instance_valid(_home) or _home.is_queued_for_deletion():
		return  # ekranu już nie ma – druk zniknie razem z nakładką
	for a: Array in _aside:
		(a[0] as Control).position.x = a[1]
	_imprint.queue_free()
	if _old != null:
		_old.modulate.a = 1.0
	_root.remove_child(_form)
	_home.add_child(_form)
	_home.move_child(_form, _home_index)
	_form.position = _home_pos
	_form.scale = Vector2.ONE
	_form.mouse_filter = Control.MOUSE_FILTER_STOP
	_form.texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE


func _full(col: Color) -> ColorRect:
	var c := ColorRect.new()
	c.color = col
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(c)
	return c


## Krople: stały układ (indeksy, bez losowania – tylko wygląd).
func _roll_drops() -> void:
	_drops.clear()
	for i in DROPS:
		var a := TAU * (float(i) * 0.618 + 0.07)
		var v := 620.0 + float((i * 37) % 11) * 78.0
		var dir := Vector2(cos(a), sin(a) * 0.7)
		_drops.append([dir * 105.0, dir * v + Vector2(0, -420), 4.0 + float((i * 5) % 4) * 3.0,
			Pal.SCAB if i % 3 == 0 else Pal.BLOOD])


# --- oś czasu ---

func _process(delta: float) -> void:
	_t += delta
	_age += delta
	match _mode:
		&"play":
			if not _hit and _t >= HIT_AT:
				_hit = true
				stamp_hit.emit()
			_apply_play()
		&"black":
			# klatka pełnej czerni jest już na ekranie – można podmieniać scenę
			_mode = &""
			_give_back()
			set_process(false)
			finished.emit()
		&"reveal":
			_black.color.a = 1.0 - clampf(_t / REVEAL_S, 0.0, 1.0)
			if _t >= REVEAL_S:
				set_process(false)
				revealed.emit()
				queue_free()


func _apply_play() -> void:
	var calm := Settings.reduce_motion
	_dim.color.a = DIM_A * clampf(_age / DIM_S, 0.0, 1.0)
	if _old != null:
		_old.modulate.a = OLD_INK if calm else lerpf(1.0, OLD_INK, clampf(_t / DIM_S, 0.0, 1.0))
	if calm:
		_form.position = _from
		_form.scale = _from_s
	else:
		_apply_front()
		_apply_tool()
		_fx.queue_redraw()
	# odcisk widać dopiero, gdy stempel się podnosi
	_imprint.visible = _t >= UP_AT
	var b := clampf((_t - (total_s() - BLACK_S)) / BLACK_S, 0.0, 1.0)
	_black.color.a = b
	if b >= 1.0:
		_mode = &"black"


## Druk idzie na środek ekranu i rośnie (uniesienie wskazanego druku wyrównane), sąsiednie rozsuwają się na boki.
func _apply_front() -> void:
	var k := clampf(_t / FRONT_AT_S, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	var to := (_root.get_viewport_rect().size - LevelOrderForm.SIZE * FRONT_S) * 0.5 - _form.lift() * FRONT_S
	_form.scale = _from_s.lerp(Vector2.ONE * FRONT_S, k)
	_form.position = _from.lerp(to.round(), k) + _shake()
	for a: Array in _aside:
		if is_instance_valid(a[0]):
			(a[0] as Control).position.x = a[1] + a[2] * ASIDE * k


## Środek odcisku na ekranie.
func _mark() -> Vector2:
	return _form.position + (_form.lift() + _imprint.position + _imprint.size * 0.5) * _form.scale


## Stempel: spada z dużej skali (przyspieszając), stoi HIT_STOP, odskakuje w górę odsłaniając odcisk.
func _apply_tool() -> void:
	_tool.visible = _t >= FALL_AT and _t < UP_AT + LIFT_S
	if not _tool.visible:
		return
	var foot := _mark() + Vector2(0, TOOL_DY)
	var s := TOOL_S
	var dy := 0.0
	var a := 1.0
	if _t < HIT_AT:
		var f := pow((_t - FALL_AT) / (HIT_AT - FALL_AT), 2.4)
		s = lerpf(TOOL_FROM_S, TOOL_S, f)
		dy = -FALL_DY * (1.0 - f)
		a = clampf((_t - FALL_AT) / 0.05, 0.0, 1.0)
	elif _t >= UP_AT:
		var u := (_t - UP_AT) / LIFT_S
		s = lerpf(TOOL_S, TOOL_S * 1.5, u * u)
		dy = -FALL_DY * 1.15 * u * u
		a = 1.0 - smoothstep(0.55, 1.0, u)
	_tool.scale = Vector2(s, s)
	_tool.position = foot + Vector2(0, dy) - _tool.pivot_offset
	_tool.modulate.a = a


## Wstrząs dopiero po zatrzymaniu klatki.
func _shake() -> Vector2:
	var i := int((_t - UP_AT) / SHAKE_STEP)
	return SHAKE[i] if _t >= UP_AT and i < SHAKE.size() else Vector2.ZERO


## Cień stempla na druku przed uderzeniem i lecące krople tuszu po nim.
func _draw_fx() -> void:
	if Settings.reduce_motion:
		return
	if _t >= FALL_AT and _t < HIT_AT:
		var f := pow((_t - FALL_AT) / (HIT_AT - FALL_AT), 2.4)
		_fx.draw_set_transform(_mark() + Vector2(0, 22), 0.0, Vector2(1.0, 0.5))
		for i in SHADE_RINGS:  # miękki brzeg z kilku warstw
			_fx.draw_circle(Vector2.ZERO, lerpf(210.0, 125.0, f) * (1.0 - i * 0.07), Color(Pal.INK, 0.11 * f))
		_fx.draw_set_transform(Vector2.ZERO)
	var d := _t - UP_AT
	if d < 0.0 or d > DROP_LIFE:
		return
	for q: Array in _drops:
		var p: Vector2 = _mark() + q[0] + q[1] * d + Vector2(0, DROP_GRAV * 0.5 * d * d)
		var side := roundf(float(q[2]) * (1.0 - d / DROP_LIFE * 0.6))
		_fx.draw_rect(Rect2((p - Vector2(side, side) * 0.5).round(), Vector2(side, side)), q[3])
