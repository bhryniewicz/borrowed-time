# CreditHourOffer – przycisk oferty „Godzina na kredyt” w Piwnicy: mały kwit `KREDYT N-0` na gwoździu na tylnej
# ścianie (papier, pasek i pismo jak druk poziomu, art/v3/gen_credit_hour.py; bez stempelka), na nim kwota i czas do
# końca oferty (pasek + m:ss). Pojawia się, gdy snapshot.credit.state = `offered`; klik / Enter / `C` →
# `credit_open`. Gdy czas minie, oferta przepadnie albo zostanie wzięta – kartka odpada z gwoździa i blaknie (po
# powrocie z ekranu działu kadr). „Ogranicz ruch” – samo krótkie wyblaknięcie. Stan czyta z Piwnicy (`sync`), nic nie
# liczy.
class_name CreditHourOffer
extends Control

const SIZE := Vector2(184, 216)
const AT := Vector2(808, 36)  # wnęka tylnej ściany między sztandarami
const PIVOT := Vector2(92, 13)  # gwóźdź (gen_credit_hour.py: NAIL)
const NAIL := 22.0
const HALO_PAD := 28.0  # gen_credit_hour.py: HALO
const BAND := Rect2(22, 23, 140, 24)
const HALO_A := 0.75
const BAR := Rect2(30, 130, 124, 12)
const LOW_S := 6.0
const IN_S := 0.45
const OUT_S := 0.95
const FADE_S := 0.3
const TIP := Vector2(380, 212)  # `form_credit_tip`
const TIP_GAP := 20.0
const TIP_X := 30.0
const TIP_W := 324.0
const SHADOW_A := 0.6
const KEY := KEY_C

var _phase := &""  # &"" (schowana) | &"in" | &"idle" | &"out"
var _t := 0.0
var _left := 0.0
var _total := 1.0
var _hover := false
var _paper: Control
var _nail: TextureRect
var _halo: TextureRect
var _sum: Label
var _time: Label
var _tip: Control
var _tip_text: Label


func _init() -> void:
	name = "CreditOffer"
	size = SIZE
	position = AT
	visible = false
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_paper = Control.new()
	_paper.size = SIZE
	_paper.pivot_offset = PIVOT
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_paper)
	_halo = _art(&"credit_hour_offer_halo", Rect2(Vector2.ZERO, SIZE).grow(HALO_PAD))
	_halo.modulate.a = 0.0
	_paper.add_child(_halo)
	_sheet(_paper, &"credit_hour_offer", SIZE, Vector2(5, 7))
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
	_band(_paper, "UI_CREDIT_OFFER_NO", BAND, HORIZONTAL_ALIGNMENT_CENTER)
	_sum = _line(46, true, Pal.INK, Rect2(0, 61, SIZE.x, 48))
	_line(20, false, Pal.SCAB_DEEP, Rect2(0, 104, SIZE.x, 24)).text = tr("UI_CREDIT_ON_CREDIT")
	_time = _line(32, true, Pal.SCAB, Rect2(0, 148, SIZE.x, 34))
	_build_tip()


static func _art(id: StringName, r: Rect2) -> TextureRect:
	return LevelPaper.art(UiAssets.texture(id), r)


## Papier z cieniem jak pod drukiem poziomu.
static func _sheet(parent: Control, id: StringName, px: Vector2, shadow: Vector2) -> void:
	var shade := _art(id, Rect2(shadow, px))
	shade.self_modulate = Color(Pal.VOID, SHADOW_A)
	parent.add_child(shade)
	parent.add_child(_art(id, Rect2(Vector2.ZERO, px)))


## Napis na bordowym pasku (Silkscreen 16, jak druk poziomu).
func _band(parent: Control, key: String, r: Rect2, align: HorizontalAlignment) -> void:
	var l := LevelPaper.ink(tr(key), 16, Pal.BONE, r, align)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(l)


func _line(px: int, bold: bool, col: Color, r: Rect2) -> Label:
	var l := LevelPaper.ink("", px, col, r, HORIZONTAL_ALIGNMENT_CENTER)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	DocFont.apply(l, px, bold)
	_paper.add_child(l)
	return l


## Dymek po wskazaniu: mały druk z tym samym oznaczeniem, tytułem i warunkiem oferty.
func _build_tip() -> void:
	_tip = Control.new()
	_tip.name = "Tip"
	_tip.size = TIP
	_tip.position = Vector2(SIZE.x + TIP_GAP, 0)
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.visible = false
	add_child(_tip)
	_sheet(_tip, &"form_credit_tip", TIP, Vector2(8, 10))
	var head := Rect2(TIP_X, BAND.position.y, TIP_W, BAND.size.y)
	_band(_tip, "UI_FORM_COMPANY", head, HORIZONTAL_ALIGNMENT_LEFT)
	_band(_tip, "UI_CREDIT_OFFER_NO", head, HORIZONTAL_ALIGNMENT_RIGHT)
	var title := LevelPaper.ink(tr("COUNTER_CREDIT_HOUR_NAME") + " [%s]" % OS.get_keycode_string(KEY), 26, Pal.INK,
		Rect2(TIP_X, 64, TIP_W, 32))
	DocFont.apply(title, 24, true)
	_tip.add_child(title)
	_tip_text = LevelPaper.body("", Pal.SCAB_DEEP, Rect2(TIP_X, 98, TIP_W, 80))
	DocFont.apply(_tip_text, 23)
	_tip_text.add_theme_constant_override(&"line_spacing", LevelOrderForm.TEXT_LEAD)
	_tip.add_child(_tip_text)


## `credit` – run.credit ze snapshotu, wołane co klatkę przez Piwnicę.
func sync(credit: Dictionary) -> void:
	match str(credit.get("state", "")):
		"offered":
			_total = maxf(0.001, float(credit.get("timer_total_s", 1.0)))
			_left = float(credit.get("timer_s", 0.0))
			var sand := Hourglass.format_seconds(roundi(float(credit.get("sand_s", 0.0))))
			_sum.text = "+" + sand
			_time.text = Hourglass.format_seconds(ceili(_left))
			_time.add_theme_color_override(&"font_color", Pal.BLOOD if _left <= LOW_S else Pal.SCAB)
			_tip_text.text = tr("UI_CREDIT_TIP").format({"sand": sand})
			_paper.get_node(^"Ink").queue_redraw()
			if _phase == &"" or _phase == &"out":
				_go(&"in")
		"open":
			pass  # ekran działu kadr zasłania Piwnicę – kartka czeka, aż zniknie
		_:
			var covered := not get_tree().get_nodes_in_group(CreditHourScreen.GROUP).is_empty()
			if (_phase == &"in" or _phase == &"idle") and not covered:
				_time.text = Hourglass.format_seconds(ceili(float(credit.get("timer_s", 0.0))))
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
	_apply()


func _active() -> bool:
	return _phase == &"in" or _phase == &"idle"


func _set_hover(v: bool) -> void:
	_hover = v
	if v and _active():
		AudioHub.play("ui_hover")
	_refresh()


func _refresh() -> void:
	var lit := _active() and (_hover or has_focus())
	_halo.modulate.a = HALO_A if lit else 0.0
	if _tip != null:
		_tip.visible = lit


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
	_paper.position = Vector2(dy * 0.12, dy)
	_paper.modulate.a = a
	_nail.modulate.a = a if _phase != &"out" else 1.0 - smoothstep(0.7, 1.0, _t / OUT_S)


func _draw_bar(c: Control) -> void:
	c.draw_rect(BAR, Pal.VOID)
	var inner := BAR.grow(-2)
	inner.size.x = roundf(inner.size.x * clampf(_left / _total, 0.0, 1.0))
	c.draw_rect(inner, Pal.BLOOD if _left <= LOW_S else Pal.FLESH)
