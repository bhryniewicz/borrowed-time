# ClockNiche – MAKIETA (24.12.2026, nie wpięta w grę): zegar terminu zamiast klepsydry w prawym panelu Piwnicy.
# Ten sam prostokąt i te same wejścia co HourglassNiche (`timer_rect`, `hold_ticks`, `release_ticks`, `clear_held`,
# `refresh`), więc podmiana to jedna linia w SidePanelJ4. Zegar wisi w slocie `hourglass`, cyfry w slocie `timer`.
# * Pozostały czas = jasna część tarczy od wskazówki do XII; miniona część jest wypalona. Ostatnie 10% terminu
#   (czerwone pole przy XII) albo alarm piasku: cała reszta czerwona, poświata i tykanie coraz szybsze.
# * `variant` A – pełna tarcza z jedną wskazówką; B – czas na obręczy, w środku mechanizm: chodzi, gdy czas płynie,
#   staje w pauzie, cofa się przy zysku czasu.
# * Zysk czasu: wskazówka cofa się, odzyskany wycinek jaśnieje, tabliczka „+0:30” pod zegarem.
# * Pauza: szarość, wszystko stoi, znak pauzy na tarczy. „Ogranicz ruch”: bez tykania, cofania, pulsu i jazdy napisu.
# Zegar = ilustracja (three.js → PNG, art/v3/three/clock/), filtr liniowy; napisy i ramki – tylko Pal.
# `follow_run` false – wartości podaje wołający (set_time / set_paused / set_alarm / gain), np. sonda.
class_name ClockNiche
extends Control

const SHADER := preload("res://shaders/clock_layer.gdshader")
const CENTER := Vector2(260, 124)  # środek kadru warstw (px panelu)
const FRAME := Vector2(160, 160)
const PIVOT := Vector2(80, 84)  # oś wskazówki w kadrze
const MOVE_AT := Rect2(45, 49, 70, 70)  # okno mechanizmu w kadrze
const MOVE_FRAMES := 48
const FRAMES_PER_TICK := 6
const LAST_PART := 0.1  # czerwone pole na tarczy (część terminu)
const TICK_CALM := 1.0  # tyknięć na sekundę
const TICK_ALARM := Vector2(2.0, 5.0)  # początek czerwonego pola → zero
const KICK := 0.035  # drgnięcie wskazówki przy tyknięciu (rad)
const GAIN_S := 0.9
const PLATE_S := 1.7
const REWIND_FPS := 60.0
const PAUSED_DIM := 0.62
const TIMER_SIZE := 40
const TIMER_SHADOW := 3
const DIGIT_CAP := 0.625
const COST_H := 16
const COST_GAP := 4
const COST_EVERY_S := 0.25
const SPIN_ACTION := &"pull_lever"
## ikona czasu przy koszcie (zamiast małej klepsydry), komórka 2 px: # obrys, o tarcza, x wskazówki
const MINI: Array[String] = [
	"..####..", ".#oooo#.", "#ooxooo#", "#ooxooo#", "#ooxxxo#", "#oooooo#", ".#oooo#.", "..####..",
]

var follow_run := true
## Slot czasu w układzie węzła (jak w HourglassNiche).
var timer_rect := Rect2()

var _variant: StringName = &"A"
var _left := 1.0
var _total := 1.0
var _paused := false
var _alarm := false
var _held_ticks := 0
var _peak_ticks := 0  # termin = największy zapas czasu w tym życiu
var _shown := 1.0  # część terminu pokazana wskazówką
var _tick_t := 0.0  # faza tykania (tyknięcia)
var _move_f := 0.0  # klatka mechanizmu
var _gain_t := -1.0
var _gain_from := 0.0
var _plate_t := -1.0
var _pulse := 0.0
var _cost_t := 0.0

var _face: Control
var _layers: Array[TextureRect] = []
var _dial: TextureRect
var _dial_mat: ShaderMaterial
var _move: TextureRect
var _move_tex: AtlasTexture
var _hand: TextureRect
var _hand_shadow: TextureRect
var _glow: TextureRect
var _bars: Control
var _timer: Label
var _cost: Control
var _cost_l: Label
var _plate: Control
var _plate_l: Label


func _init(which: StringName = &"A") -> void:
	_variant = which
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box := SidePanelSlots.union(["hourglass", "timer"])
	position = box.position
	size = box.size
	custom_minimum_size = box.size
	timer_rect = Rect2(SidePanelSlots.rect("timer").position - box.position, SidePanelSlots.rect("timer").size)
	_make_face()
	_make_timer()
	_make_cost()
	_make_plate()


func _ready() -> void:
	add_to_group(ReelNearMiss.SECRET_GROUP)
	for s: Signal in [EventBus.sand_changed, EventBus.sand_rate_changed, EventBus.alarm_started,
			EventBus.alarm_ended, EventBus.pause_changed, EventBus.settings_changed]:
		s.connect(func(_p: Dictionary) -> void: refresh())
	EventBus.life_started.connect(func(_p: Dictionary) -> void:
		_peak_ticks = 0
		refresh())
	refresh()
	_shown = _frac()
	_paint()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


# --- wejścia ---------------------------------------------------------------------------------------------------

## Pozostały czas i cały termin (s).
func set_time(left_s: float, total_s: float) -> void:
	_left = maxf(0.0, left_s)
	_total = maxf(0.001, total_s)
	if _gain_t < 0.0:
		_shown = _frac()
	_texts()
	_paint()


func set_paused(on: bool) -> void:
	_paused = on
	_texts()
	_paint()


func set_alarm(on: bool) -> void:
	_alarm = on
	_texts()
	_paint()


## Zysk czasu (s) już doliczony w `set_time` – pokaz: cofnięcie wskazówki i tabliczka.
func gain(seconds: float) -> void:
	if seconds <= 0.0:
		return
	_plate_l.text = "+" + Hourglass.format_seconds(ceili(seconds))
	_plate_t = 0.0
	if not Settings.reduce_motion:
		_gain_from = clampf((_left - seconds) / _total, 0.0, 1.0)
		_shown = _gain_from
		_gain_t = 0.0
	_place_plate()
	_paint()


## Wygrany czas (tiki), którego jeszcze nie pokazujemy – jak HourglassNiche.
func hold_ticks(n: int) -> void:
	_held_ticks += maxi(0, n)
	refresh.call_deferred()


func release_ticks(n: int) -> void:
	var given := clampi(n, 0, _held_ticks)
	_held_ticks -= given
	refresh()
	gain(DB.balance.ticks_to_s(given))


func clear_held() -> void:
	_held_ticks = 0
	refresh()


func refresh() -> void:
	if follow_run:
		var shown := maxi(0, Run.sand_ticks - _held_ticks)
		_peak_ticks = maxi(_peak_ticks, shown)
		_paused = Hourglass.is_paused()
		_alarm = Hourglass.alarm
		set_time(DB.balance.ticks_to_s(shown), DB.balance.ticks_to_s(_peak_ticks))
		return
	_texts()
	_paint()


# --- ruch ------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_cost_t -= delta
	if follow_run and _cost_t <= 0.0:
		_cost_t = COST_EVERY_S
		_refresh_cost()
	if _plate_t >= 0.0:
		_plate_t += delta
		if _plate_t >= PLATE_S:
			_plate_t = -1.0
		_place_plate()
	if _gain_t >= 0.0:  # cofanie: działa też w pauzie, bo zysk czasu przychodzi z okien, które ją trzymają
		_gain_t += delta
		var k := clampf(_gain_t / GAIN_S, 0.0, 1.0)
		_shown = lerpf(_gain_from, _frac(), 1.0 - pow(1.0 - k, 3.0))
		_move_f = fposmod(_move_f - delta * REWIND_FPS * (1.0 - k * 0.7), MOVE_FRAMES)
		if k >= 1.0:
			_gain_t = -1.0
			_tick_t = floorf(_move_f / FRAMES_PER_TICK)
	elif _running():
		_tick_t += delta * _tick_rate()
		_move_f = fposmod(_tick_t * FRAMES_PER_TICK, MOVE_FRAMES)
	_pulse = 0.5 if Settings.reduce_motion else pow(1.0 - fposmod(_tick_t, 1.0), 1.5)
	_paint()


func _running() -> bool:
	return not _paused and not Settings.reduce_motion and _left > 0.0


func _frac() -> float:
	return clampf(_left / _total, 0.0, 1.0)


func _red() -> bool:
	return _alarm or _frac() <= LAST_PART


func _tick_rate() -> float:
	if not _red():
		return TICK_CALM
	return lerpf(TICK_ALARM.y, TICK_ALARM.x, clampf(_frac() / LAST_PART, 0.0, 1.0))


# --- obraz -----------------------------------------------------------------------------------------------------

func _paint() -> void:
	if _dial == null:
		return
	var red := _red()
	for r in _layers:
		var m := r.material as ShaderMaterial
		m.set_shader_parameter(&"gray", 1.0 if _paused else 0.0)
		m.set_shader_parameter(&"dim", PAUSED_DIM if _paused else 1.0)
	_dial_mat.set_shader_parameter(&"left_frac", _shown)
	_dial_mat.set_shader_parameter(&"red_amt", 1.0 if red else 0.0)
	_dial_mat.set_shader_parameter(&"gain_from", _gain_from)
	_dial_mat.set_shader_parameter(&"gain_amt", 1.0 - _gain_t / GAIN_S if _gain_t >= 0.0 else 0.0)
	var kick := 0.0
	if _running() and _gain_t < 0.0:
		var p := fposmod(_tick_t, 1.0)
		kick = sin(p * TAU * 3.0) * exp(-p * 9.0) * KICK
	var a := (1.0 - _shown) * TAU + kick
	_hand.rotation = a
	_hand_shadow.rotation = a
	_glow.visible = red and not _paused
	_glow.modulate = Color(Pal.ALARM, 0.1 + 0.32 * _pulse)
	if _move != null:
		var cell := _move_tex.region.size
		var i := int(_move_f) % MOVE_FRAMES
		var cols := int(_move_tex.atlas.get_width() / cell.x)
		@warning_ignore("integer_division")
		_move_tex.region.position = Vector2(i % cols, i / cols) * cell
	_bars.visible = _paused


func _texts() -> void:
	if _timer == null:
		return
	_timer.text = Hourglass.format_seconds(ceili(_left))
	_timer.add_theme_color_override(&"font_color", Pal.ALARM if _red() else Pal.BONE_SHADE)
	_timer.modulate = Color.WHITE.darkened(0.3) if _paused else Color.WHITE
	_timer.tooltip_text = tr("HUD_SAND")
	_timer.position = _timer_pos()


func _make_face() -> void:
	_face = Control.new()
	_face.name = "Clock"
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.position = CENTER - FRAME * 0.5 - position
	_face.size = FRAME
	add_child(_face)
	var v := String(_variant).to_lower()
	_layer(&"clock_back")
	if _variant == &"B":
		_move_tex = AtlasTexture.new()
		_move_tex.atlas = UiAssets.texture(&"clock_move")
		var cell: Array = UiAssets.entry(&"clock_move").get("cell", [140, 140])
		_move_tex.region = Rect2(0, 0, float(cell[0]), float(cell[1]))
		_move = _layer(&"clock_move", _move_tex)
		_move.position = MOVE_AT.position
		_move.size = MOVE_AT.size
	_dial = _layer(StringName("clock_dial_%s_full" % v))
	_dial_mat = _dial.material
	_dial_mat.set_shader_parameter(&"dial", true)
	_dial_mat.set_shader_parameter(&"center", PIVOT / FRAME)
	_dial_mat.set_shader_parameter(&"spent", UiAssets.texture(StringName("clock_dial_%s_spent" % v)))
	_dial_mat.set_shader_parameter(&"red", UiAssets.texture(StringName("clock_dial_%s_alarm" % v)))
	var hand_id := StringName("clock_hand_%s" % v)
	_hand_shadow = _layer(hand_id)
	_hand_shadow.position = Vector2(2, 3)
	_hand_shadow.self_modulate = Color(Color.BLACK, 0.42)  # cień wskazówki – część ilustracji
	_hand = _layer(hand_id)
	for h: TextureRect in [_hand, _hand_shadow]:
		h.pivot_offset = PIVOT
	_layer(&"clock_glass")
	_layer(&"clock_case")
	_glow = _layer(&"clock_glow")
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_layers.erase(_glow)
	_glow.material = add
	_bars = Control.new()
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.draw.connect(_draw_bars)
	_face.add_child(_bars)


func _layer(id: StringName, tex: Texture2D = null) -> TextureRect:
	var r := TextureRect.new()
	r.name = String(id).to_pascal_case()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.texture = tex if tex != null else UiAssets.texture(id)
	r.size = FRAME
	UiAssets.apply_filter(r, id)
	var m := ShaderMaterial.new()
	m.shader = SHADER
	r.material = m
	_face.add_child(r)
	_layers.append(r)
	return r


## Znak pauzy na tarczy (UI pikselowe).
func _draw_bars() -> void:
	var o := PIVOT + Vector2(0, 26)
	_bars.draw_rect(Rect2(o - Vector2(14, 12), Vector2(28, 24)), Pal.VOID)
	_bars.draw_rect(Rect2(o - Vector2(12, 10), Vector2(24, 20)), Pal.VOID_2)
	for x: float in [-7.0, 2.0]:
		_bars.draw_rect(Rect2(o + Vector2(x, -7), Vector2(5, 14)), Pal.BONE)


func _make_timer() -> void:
	_timer = UiBits.label("0:00", &"LabelTimer")
	_timer.name = "Timer"
	_timer.add_theme_font_size_override(&"font_size", TIMER_SIZE)
	_timer.add_theme_color_override(&"font_shadow_color", Pal.INK)
	_timer.add_theme_constant_override(&"shadow_offset_x", TIMER_SHADOW)
	_timer.add_theme_constant_override(&"shadow_offset_y", TIMER_SHADOW)
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_timer.position = timer_rect.position
	_timer.size = timer_rect.size
	_timer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_timer)


func _cap_h() -> float:
	return roundf(TIMER_SIZE * DIGIT_CAP)


func _group_top() -> float:
	var h: float = _cap_h() + (float(COST_GAP + COST_H) if _cost != null and _cost.visible else 0.0)
	return timer_rect.position.y + roundf((timer_rect.size.y - h) * 0.5)


func _timer_pos() -> Vector2:
	var f := _timer.get_theme_font(&"font")
	var top := 0.0
	if f != null:
		top = roundf((_timer.size.y - f.get_height(TIMER_SIZE)) * 0.5) + f.get_ascent(TIMER_SIZE) - _cap_h()
	return Vector2(timer_rect.position.x, _group_top() - top)


## Koszt pociągnięcia pod cyframi (jak w HourglassNiche), z małym zegarem zamiast klepsydry.
func _make_cost() -> void:
	_cost = Control.new()
	_cost.name = "SpinCost"
	_cost.mouse_filter = Control.MOUSE_FILTER_STOP
	_cost.visible = false
	_cost.draw.connect(_draw_mini)
	add_child(_cost)
	_cost_l = UiBits.label("", &"LabelLabel", Pal.BONE_SHADE)
	_cost.add_child(_cost_l)


func _draw_mini() -> void:
	var col := {"#": Pal.FLESH_DARK, "o": Pal.BONE_SHADE, "x": Pal.VOID}
	for y in MINI.size():
		for x in MINI[y].length():
			if col.has(MINI[y][x]):
				_cost.draw_rect(Rect2(x * 2, y * 2, 2, 2), col[MINI[y][x]])


func _refresh_cost() -> void:
	if ReelNearMiss.secret:
		return
	var a := {}
	for x: Dictionary in GameAPI.available_actions():
		if StringName(str(x.get("id", ""))) == SPIN_ACTION:
			a = x
			break
	var cost := float((a.get("cost", {}) as Dictionary).get("sand_s", 0.0))
	show_cost(cost, not a.is_empty() and bool(a.get("enabled", false)))


func show_cost(cost_s: float, ok: bool) -> void:
	_cost.visible = cost_s > 0.0
	_cost_l.text = Hourglass.format_seconds(ceili(cost_s))
	_cost_l.add_theme_color_override(&"font_color", Pal.BONE_SHADE if ok else Pal.FLESH_DARK)
	_cost.tooltip_text = tr("HUD_LEVER_COST_FMT").format({"t": _cost_l.text})
	_cost_l.reset_size()
	_cost_l.position = Vector2(20, roundf((COST_H - _cost_l.size.y) * 0.5))
	_cost.size = Vector2(20 + _cost_l.size.x, COST_H)
	_cost.position = Vector2(roundf(timer_rect.get_center().x - _cost.size.x * 0.5), _group_top() + _cap_h() + COST_GAP)
	_timer.position = _timer_pos()


## Tabliczka zysku pod zegarem.
func _make_plate() -> void:
	_plate = Control.new()
	_plate.name = "Gain"
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.size = Vector2(92, 30)
	_plate.visible = false
	_plate.draw.connect(func() -> void:
		_plate.draw_rect(Rect2(Vector2.ZERO, _plate.size), Pal.VOID)
		_plate.draw_rect(Rect2(Vector2.ONE, _plate.size - Vector2(2, 2)), Pal.BONE_SHADE)
		_plate.draw_rect(Rect2(Vector2(3, 3), _plate.size - Vector2(6, 6)), Pal.VOID_2))
	_plate_l = UiBits.label("", &"LabelTitle", Pal.BONE)
	_plate_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_plate_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_plate_l.size = _plate.size
	_plate.add_child(_plate_l)
	add_child(_plate)


func _place_plate() -> void:
	_plate.visible = _plate_t >= 0.0
	var rise := 0.0 if Settings.reduce_motion else 8.0 * (1.0 - clampf(_plate_t / 0.18, 0.0, 1.0))
	_plate.position = Vector2(CENTER.x - _plate.size.x * 0.5, 190.0 + roundf(rise)) - position
