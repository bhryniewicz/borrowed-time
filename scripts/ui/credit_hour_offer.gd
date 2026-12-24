# CreditHourOffer – przycisk oferty „Godzina na kredyt” w Piwnicy: mały świstek na gwoździu tuż przy prawym panelu
# (papier i pismo jak na drukach, ale bez nadruku i oznaczenia – to nie wniosek; art/v3/gen_credit_hour.py), na nim
# jedna liczba – kwota – i pasek czasu do końca oferty (bez odliczania cyframi, autor 24.12.2026): kurczy się, a przez
# ostatnie LOW_S s pulsuje czerwienią („Ogranicz ruch” – stała czerwień). Pojawia się, gdy snapshot.credit.state =
# `offered`; klik / Enter / `C` → `credit_open`. Gdy czas minie, oferta przepadnie albo zostanie wzięta – kartka odpada
# z gwoździa i blaknie (po powrocie z ekranu działu kadr). „Ogranicz ruch” – samo krótkie wyblaknięcie. Stan czyta
# z Piwnicy (`sync`), nic nie liczy.
class_name CreditHourOffer
extends Control

const SIZE := Vector2(156, 128)
const GAP := 14.0  # od lewej krawędzi prawego panelu
const TOP := 28.0
const PIVOT := Vector2(80, 22)  # gwóźdź (gen_credit_hour.py: NAIL)
const NAIL := 18.0
const HALO_PAD := 28.0  # gen_credit_hour.py: HALO
const LIFT := Vector2(-2, -4)  # wskazany kwit odchodzi od ściany
const SHADOW := Vector2(5, 7)
const HALO_A := 0.9
const SUM := Rect2(2, 44, 156, 40)  # odstęp od gwoździa (autor 24.12.2026: większy)
const BAR := Rect2(30, 87, 100, 14)
const BAR_EDGE := 2.0
const BAR_GAP := 2.0  # papier między ramką a kreską – widać, ile już ubyło
const LOW_S := 6.0
const PULSE_S := 0.25
const IN_S := 0.45
const OUT_S := 0.95
const FADE_S := 0.3
const SHADOW_A := 0.6
const KEY := KEY_C

var _phase := &""  # &"" (schowana) | &"in" | &"idle" | &"out"
var _t := 0.0
var _left := 0.0
var _total := 1.0
var _hover := false
var _paper: Control
var _shade: TextureRect
var _nail: TextureRect
var _halo: TextureRect
var _sum: Label


func _init() -> void:
	name = "CreditOffer"
	size = SIZE
	set_anchors_preset(Control.PRESET_TOP_RIGHT)  # pole gry kończy się na panelu – kwit trzyma się go w każdej proporcji
	offset_left = -GAP - SIZE.x
	offset_right = -GAP
	offset_top = TOP
	offset_bottom = TOP + SIZE.y
	visible = false
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_paper = Control.new()
	_paper.size = SIZE
	_paper.pivot_offset = PIVOT
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_paper)
	_halo = _art(&"credit_hour_offer_halo", Rect2(Vector2.ZERO, SIZE).grow(HALO_PAD))
	_halo.modulate = Color(Pal.ALARM, 0.0)
	_paper.add_child(_halo)
	_shade = _art(&"credit_hour_offer", Rect2(SHADOW, SIZE))
	_shade.self_modulate = Color(Pal.VOID, SHADOW_A)
	_paper.add_child(_shade)
	_paper.add_child(_art(&"credit_hour_offer", Rect2(Vector2.ZERO, SIZE)))
	var ink := Control.new()
	ink.size = SIZE
	ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ink.draw.connect(_draw_bar.bind(ink))
	ink.name = "Ink"
	_paper.add_child(ink)
	_nail = _art(&"credit_hour_nail", Rect2(PIVOT - Vector2.ONE * NAIL * 0.5, Vector2.ONE * NAIL))
	add_child(_nail)
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))
	focus_entered.connect(_refresh)
	focus_exited.connect(_refresh)


func _ready() -> void:
	_sum = _line(38, Pal.INK, SUM)


static func _art(id: StringName, r: Rect2) -> TextureRect:
	return LevelPaper.art(UiAssets.texture(id), r)


func _line(px: int, col: Color, r: Rect2) -> Label:
	var l := LevelPaper.ink("", px, col, r, HORIZONTAL_ALIGNMENT_CENTER)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	DocFont.apply(l, px, true)
	_paper.add_child(l)
	return l


## `credit` – run.credit ze snapshotu, wołane co klatkę przez Piwnicę.
func sync(credit: Dictionary) -> void:
	match str(credit.get("state", "")):
		"offered":
			_total = maxf(0.001, float(credit.get("timer_total_s", 1.0)))
			_left = float(credit.get("timer_s", 0.0))
			_sum.text = "+" + Hourglass.format_seconds(roundi(float(credit.get("sand_s", 0.0))))
			_paper.get_node(^"Ink").queue_redraw()
			if _phase == &"" or _phase == &"out":
				_go(&"in")
		"open":
			pass  # ekran działu kadr zasłania Piwnicę – kartka czeka, aż zniknie
		_:
			var covered := not get_tree().get_nodes_in_group(CreditHourScreen.GROUP).is_empty()
			if (_phase == &"in" or _phase == &"idle") and not covered:
				_left = float(credit.get("timer_s", 0.0))
				_paper.get_node(^"Ink").queue_redraw()
				_go(&"out")


## Nowe życie / wczytanie: bez animacji.
func reset() -> void:
	_go(&"")


func _go(phase: StringName) -> void:
	_phase = phase
	_t = 0.0
	visible = phase != &""
	if phase == &"in":
		AudioHub.play("papyrus_line")
	if phase == &"out" and has_focus():
		release_focus()
	mouse_filter = Control.MOUSE_FILTER_IGNORE if phase == &"out" else Control.MOUSE_FILTER_STOP
	_refresh()


func _active() -> bool:
	return _phase == &"in" or _phase == &"idle"


func _set_hover(v: bool) -> void:
	_hover = v
	if v and _active():
		AudioHub.play("ui_hover")
	_refresh()


func _refresh() -> void:
	_halo.modulate.a = HALO_A if _lit() else 0.0
	_apply()


func _lit() -> bool:
	return _active() and (_hover or has_focus())


func press() -> void:
	if _active():
		AudioHub.play("order_pick")
		GameAPI.decide({"id": "credit_open"})


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if (mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT) or e.is_action_pressed(&"ui_accept"):
		accept_event()
		press()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k.pressed and not k.echo and k.keycode == KEY and is_visible_in_tree() and _active():
		get_viewport().set_input_as_handled()
		press()


func _process(delta: float) -> void:
	if _phase == &"":
		return
	_t += delta
	if _phase == &"in" and _t >= IN_S:
		_phase = &"idle"
	elif _phase == &"out" and _t >= (FADE_S if Settings.reduce_motion else OUT_S):
		_go(&"")
	_apply()


## Wejście: kartka zawisa i kołysze się na gwoździu; wyjście: obrywa się z jednej strony, spada i blaknie.
func _apply() -> void:
	var rot := 0.0
	var dy := 0.0
	var a := 1.0
	var calm := Settings.reduce_motion
	match _phase:
		&"in":
			var k := clampf(_t / IN_S, 0.0, 1.0)
			a = clampf(k * 2.5, 0.0, 1.0)
			rot = 0.0 if calm else deg_to_rad(9.0) * cos(k * TAU * 1.25) * pow(1.0 - k, 1.5)
		&"out":
			var k := clampf(_t / (FADE_S if calm else OUT_S), 0.0, 1.0)
			a = 1.0 - k if calm else 1.0 - smoothstep(0.45, 1.0, k)
			if not calm:
				rot = deg_to_rad(16.0) * smoothstep(0.0, 0.6, k)
				dy = 150.0 * pow(maxf(0.0, k - 0.22) / 0.78, 2.0)
	_paper.rotation = rot
	var lift := LIFT if _lit() and not calm else Vector2.ZERO
	_paper.position = Vector2(dy * 0.12, dy) + lift
	_shade.position = SHADOW - lift * 1.5
	_paper.modulate.a = a
	_nail.modulate.a = a if _phase != &"out" else 1.0 - smoothstep(0.7, 1.0, _t / OUT_S)


func _draw_bar(c: Control) -> void:
	var low := _left <= LOW_S
	var lit := low and (Settings.reduce_motion or int(_left / PULSE_S) % 2 == 0)
	c.draw_rect(BAR.grow(-BAR_EDGE * 0.5), Pal.VOID, false, BAR_EDGE)
	var inner := BAR.grow(-BAR_EDGE - BAR_GAP)
	inner.size.x = roundf(inner.size.x * clampf(_left / _total, 0.0, 1.0))
	c.draw_rect(inner, Pal.ALARM if lit else Pal.BLOOD if low else Pal.SCAB)
