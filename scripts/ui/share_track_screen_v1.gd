# WERSJA 1 (23.12.2026) – poprzedni koncept, zostaje do porównania na prośbę autora; nowy: share_track_screen.gd.
# KURS UDZIAŁÓW – propozycja alternatywnego meta-postępu (pomysł autora 23.12.2026): zamiast kupowania perków udziały
# z kolejnych zleceń podnoszą kurs firmy, a kolejne progi same odblokowują Maszyny, druki, symbole, ludzi i Kręgi.
# Ekran NIE jest podpięty do gry: dane dostaje przez `setup` (sonda tests/scenes/share_track_probe.tscn), niczego nie
# zapisuje i nie woła GameAPI. Akta pracownika (scar_tree_screen.gd) zostają bez zmian.
#   setup({"shares": 240, "seen": 140, "track": [{id, kind, icon, name_key, desc_key, at}, …]})
# Wejście: linia dorysowuje się od `seen` do `shares`, kolejne pieczątki dobijają się po drodze (klik / Enter / Esc –
# od razu koniec). Obsługa: kółko, przeciąganie arkusza albo taśmy na dole; strzałki / pad – kamień po kamieniu,
# PageUp / PageDown – cały arkusz, Home / End – początek i bieżący kurs, Esc – wróć.
# „Ogranicz ruch”: od razu stan końcowy, przewijanie bez wygładzania.
class_name ShareTrackScreenV1
extends Control

signal back_pressed
## Animacja dobiegła bieżącego kursu – od teraz to on jest „ostatnio widziany”.
signal caught_up(shares: int)

const BACKDROP := preload("res://shaders/share_track_backdrop.gdshader")
const LOW_ART := &"menu_office"
const HIGH_ART := &"summary_bg_win"
const LINE_Y := 620.0  # wysokość trendu na środku ekranu
const EDGE_L := 60.0  # margines przed pierwszym i za ostatnim arkuszem
const EDGE_R := 40.0
const CHART_PAD := 40.0  # linia kończy się tyle przed brzegiem arkusza
const NOTE_GAP: Array[float] = [84.0, 122.0]  # karteczka nad linią, na zmianę niżej i wyżej
const NEAR_COUNT := 3  # tyle najbliższych kamieni widać przed odblokowaniem
const PEN_TIP := Vector2(8, 8)
const TAPE_AT := Vector2(236, 954)
const BACK_AT := Vector2(70, 955)
const QUOTE_AT := Vector2(1406, 764)
const QUOTE := Vector2(470, 170)
const CARD_GAP := 24.0
const CARD_TOP := 130.0
const CARD_BOTTOM := 940.0
const WHEEL_PX := 280.0
const FOLLOW := 9.0  # jak szybko kamera dogania cel (1/s)
const ENTER_WAIT_S := 0.45
const DRAW_PX_S := 520.0  # tempo rysowania linii
const DRAW_S := Vector2(1.2, 9.0)
const SHAKE: Array[Vector2] = [Vector2(2, 5), Vector2(-3, -3), Vector2(2, 2), Vector2.ZERO]
const SHAKE_STEP_S := 0.03
const Z_NOTE := 2  # wskazana karteczka: +1 (ShareTrackNoteV1.set_hot)
const Z_PEN := 4
const Z_HUD := 10
const Z_CARD := 30
const PEN_WOBBLE := 2.5  # stopnie

var picked := -1
var _shares := 0
var _seen := 0
var _items: Array = []
var _reached := 0
var _cam := 0.0
var _goal := 0.0
var _drag := false
var _playing := false
var _tw: Tween
var _back_mat: ShaderMaterial
var _world: Control
var _chart: ShareTrackChartV1
var _strings: Control
var _notes: Array[ShareTrackNoteV1] = []
var _pen: TextureRect
var _tape: ShareTrackTapeV1
var _num: Label
var _left: Label
var _card: ShareTrackCardV1


func setup(args: Dictionary) -> void:
	_items = args.get("track", [])
	_shares = int(args.get("shares", 0))
	_seen = clampi(int(args.get("seen", _shares)), 0, _shares)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_build_backdrop()
	_build_world()
	_build_hud()
	ScreenFit.attach(self)
	resized.connect(_place)
	_set_ink(_chart.x_of(_seen), false)
	_goal = _clamp_cam(_chart.ink_x)
	_cam = _goal
	_place()
	if _seen == _shares or Settings.reduce_motion:
		_finish()
		_cam = _goal
		_place()
	else:
		_play()


# --- budowa ---

func _build_backdrop() -> void:
	var bg := LevelPaper.art(UiAssets.texture(LOW_ART, Vector2i(1920, 1080)), Rect2(0, 0, 1920, 1080))
	bg.name = "Backdrop"
	_back_mat = ShaderMaterial.new()
	_back_mat.shader = BACKDROP
	_back_mat.set_shader_parameter(&"high_tex", UiAssets.texture(HIGH_ART, Vector2i(1920, 1080)))
	_back_mat.set_shader_parameter(&"tint", Pal.VOID)
	bg.material = _back_mat
	add_child(bg)


func _build_world() -> void:
	_world = Control.new()
	_world.name = "World"
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ScreenFit.mark(_world, &"skip", &"skip")
	add_child(_world)
	var at: Array[int] = []
	for it: Dictionary in _items:
		at.append(int(it["at"]))
	_chart = ShareTrackChartV1.new()
	_chart.name = "Chart"
	_world.add_child(_chart)
	_chart.setup(at)
	_strings = Control.new()
	_strings.name = "Strings"
	_strings.z_index = ShareTrackChartV1.Z_INK
	_strings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strings.draw.connect(_draw_strings)
	_world.add_child(_strings)
	var pad := Control.new()  # jedna warstwa karteczek
	pad.name = "Notes"
	pad.z_index = Z_NOTE
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.add_child(pad)
	for i in _items.size():
		var n := ShareTrackNoteV1.new()
		n.setup(i, _items[i])
		n.position = _chart.mile(i) - Vector2(ShareTrackNoteV1.SIZE.x * 0.5,
			ShareTrackNoteV1.SIZE.y + NOTE_GAP[i % NOTE_GAP.size()])
		n.pointed.connect(_on_note)
		n.struck.connect(_on_struck)
		pad.add_child(n)
		_notes.append(n)
	_pen = UiAssets.boxed(&"share_pen", Vector2(UiAssets.frame_size(&"share_pen")))
	_pen.name = "Pen"
	_pen.z_index = Z_PEN
	_pen.pivot_offset = PEN_TIP
	_world.add_child(_pen)


func _build_hud() -> void:
	ScreenBanner.attach(self, "UI_SHARES_TITLE")
	var q := StaffFileBits.paper(&"share_v1_quote", QUOTE)
	q.name = "Quote"
	q.position = QUOTE_AT
	q.z_index = Z_HUD
	add_child(q)
	StaffFileBits.band(q, QUOTE.x, tr("UI_SHARES_QUOTE_NO"), 38.0)
	var ic := UiAssets.boxed(&"icon_shares", Vector2(66, 66))
	ic.position = Vector2(36, 68)
	q.add_child(ic)
	_num = StaffFileBits.put(q, StaffFileBits.typed("", 44, Pal.VOID, true), Rect2(108, 64, 156, 74))
	_num.name = "Number"
	StaffFileBits.put(q, StaffFileBits.typed(tr("UI_SHARES_TO_NEXT"), 21, Pal.VOID), Rect2(288, 62, 166, 28))
	_left = StaffFileBits.put(q, StaffFileBits.typed("", 36, Pal.BLOOD, true), Rect2(288, 90, 166, 48))
	_left.name = "ToNext"
	_tape = ShareTrackTapeV1.new()
	var miles: Array[float] = []
	for i in _items.size():
		miles.append(_unit(ShareTrackChartV1.mile_x(i)))
	_tape.setup(_chart.outline(4), miles)
	_tape.position = TAPE_AT
	_tape.z_index = Z_HUD
	_tape.scrubbed.connect(func(u: float) -> void: _scroll_to(_from_unit(u)))
	add_child(_tape)
	var back := ArrowButton.back()
	back.position = BACK_AT
	back.z_index = Z_HUD
	back.pressed.connect(_go_back)
	add_child(back)


# --- kurs ---

func _chart_w() -> float:
	return _chart.end_x() - CHART_PAD - ShareTrackChartV1.START_X


func _unit(x: float) -> float:
	return (x - ShareTrackChartV1.START_X) / _chart_w()


func _from_unit(u: float) -> float:
	return ShareTrackChartV1.START_X + u * _chart_w()


## Kurs doszedł do `x`: linia, pióro, liczby i stan karteczek.
func _set_ink(x: float, animate: bool) -> void:
	_chart.set_ink(x)
	_pen.position = _chart.point_at(x) - PEN_TIP
	_reached = _chart.index_at(x) + 1
	_show_value(_chart.shares_at(x))
	for i in _notes.size():
		_notes[i].set_state(_state_of(i), animate)
	_strings.queue_redraw()


func _show_value(v: int) -> void:
	_num.text = ShareTrackNoteV1.num(v)
	_left.text = ShareTrackNoteV1.num(int(_items[_reached]["at"]) - v) if _reached < _items.size() \
		else tr("UI_SHARES_ALL")


func _state_of(i: int) -> ShareTrackNoteV1.State:
	if i < _reached:
		return ShareTrackNoteV1.State.DONE
	if i == _reached:
		return ShareTrackNoteV1.State.NEXT
	return ShareTrackNoteV1.State.NEAR if i < _reached + NEAR_COUNT else ShareTrackNoteV1.State.HIDDEN


func _play() -> void:
	_playing = true
	var from := _chart.x_of(_seen)
	var to := _chart.x_of(_shares)
	_tw = create_tween()
	_tw.tween_interval(ENTER_WAIT_S)
	_tw.tween_method(_draw_to, from, to, clampf((to - from) / DRAW_PX_S, DRAW_S.x, DRAW_S.y)) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tw.tween_callback(_finish)


func _draw_to(x: float) -> void:
	_set_ink(x, true)
	_goal = _clamp_cam(x)
	_pen.rotation_degrees = sin(x * 0.11) * PEN_WOBBLE


## Stan końcowy (także pominięcie animacji).
func _finish() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_playing = false
	_set_ink(_chart.x_of(_shares), false)
	_show_value(_shares)
	_pen.rotation = 0.0
	_goal = _clamp_cam(_chart.ink_x)
	caught_up.emit(_shares)


func playing() -> bool:
	return _playing


func _on_struck() -> void:
	AudioHub.play("stamp_hit")
	var tw := create_tween()
	for d in SHAKE:
		tw.tween_property(_chart, "position", d, SHAKE_STEP_S)


## Nitka od karteczki do punktu na linii.
func _draw_strings() -> void:
	_strings.draw_set_transform(-_strings.position)
	for i in _notes.size():
		var p := _chart.mile(i)
		if absf(p.x - _cam) > size.x * 0.5 + ShareTrackNoteV1.SIZE.x:
			continue
		var top := Vector2(p.x, _notes[i].position.y + ShareTrackNoteV1.SIZE.y - 6.0)
		if i < _reached:
			_strings.draw_line(top, p, Pal.SCAB, 3.0, true)
			continue
		_strings.draw_dashed_line(top, p, Pal.FLESH_DARK, 2.0, 8.0)
		_strings.draw_circle(p, ShareTrackChartV1.DOT, Pal.BONE, true, -1.0, true)
		_strings.draw_circle(p, ShareTrackChartV1.DOT, Pal.FLESH_DARK, false, 3.0, true)


# --- kamera ---

func _clamp_cam(x: float) -> float:
	var lo := size.x * 0.5 - EDGE_L
	return clampf(x, lo, maxf(lo, _chart.end_x() + EDGE_R - size.x * 0.5))


func _scroll_to(x: float) -> void:
	_goal = _clamp_cam(x)


## Najdalej na lewo / w prawo (sonda przewija całą oś).
func scroll_unit(u: float) -> void:
	_scroll_to(lerpf(_clamp_cam(0.0), _clamp_cam(_chart.end_x()), u))


func _process(delta: float) -> void:
	if is_equal_approx(_cam, _goal):
		return
	_cam = _goal if Settings.reduce_motion or _drag else lerpf(_cam, _goal, 1.0 - exp(-FOLLOW * delta))
	if absf(_cam - _goal) < 0.2:
		_cam = _goal
	_place()


func _place() -> void:
	var line_y := LINE_Y + (size.y - 1080.0) * 0.5
	_world.position = Vector2(size.x * 0.5 - _cam, line_y - ShareTrackChartV1.trend(_cam)).round()
	var view := Rect2(-_world.position, size)
	_chart.look(view)
	_strings.position = view.position
	_strings.size = size
	_strings.queue_redraw()
	_back_mat.set_shader_parameter(&"climb", clampf(_cam / _chart.end_x(), 0.0, 1.0))
	_tape.show_state(_unit(_chart.ink_x), Vector2(_unit(_cam - size.x * 0.5), _unit(_cam + size.x * 0.5)))
	if _card != null:
		_place_card()


# --- wskazanie ---

func note(i: int) -> ShareTrackNoteV1:
	return _notes[i]


func _on_note(i: int, on: bool) -> void:
	if _drag or _playing:
		return
	if on:
		pick(i, false)
	elif picked == i:
		pick(-1, false)


## Wskazuje kamień `i` (−1 – żaden); `follow` – kamera jedzie za nim (klawiatura, pad).
func pick(i: int, follow := true) -> void:
	if follow and i >= 0:
		_scroll_to(ShareTrackChartV1.mile_x(i))
	if i == picked:
		return
	if picked >= 0:
		_notes[picked].set_hot(false)
	picked = i
	if _card != null:
		_card.queue_free()
		_card = null
	if i < 0:
		return
	AudioHub.play("ui_hover")
	_notes[i].set_hot(true)
	_card = ShareTrackCardV1.make(i, _items[i], _notes[i].state, maxi(0, int(_items[i]["at"]) - _shares))
	_card.z_index = Z_CARD
	ScreenFit.mark(_card, &"skip", &"skip")
	add_child(_card)
	_place_card()
	_card.enter()


## Karta obok karteczki: po prawej, a gdy się nie mieści – po lewej.
func _place_card() -> void:
	var at := _world.position + _notes[picked].position
	var x := at.x + ShareTrackNoteV1.SIZE.x + CARD_GAP
	if x + ShareTrackCardV1.SIZE.x > size.x - CARD_GAP:
		x = at.x - CARD_GAP - ShareTrackCardV1.SIZE.x
	_card.position = Vector2(x, clampf(at.y - 40.0, CARD_TOP, CARD_BOTTOM - ShareTrackCardV1.SIZE.y)).round()


# --- wejście ---

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		_on_button(e as InputEventMouseButton)
	elif e is InputEventMouseMotion and _drag:
		pick(-1, false)
		_scroll_to(_goal - (e as InputEventMouseMotion).relative.x)


func _on_button(b: InputEventMouseButton) -> void:
	if b.button_index == MOUSE_BUTTON_LEFT:
		if b.pressed and _playing:
			_finish()
			return
		_drag = b.pressed
		mouse_default_cursor_shape = Control.CURSOR_DRAG if _drag else Control.CURSOR_ARROW
	elif b.pressed and not _playing:
		match b.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT:
				_scroll_to(_goal - WHEEL_PX)
			MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT:
				_scroll_to(_goal + WHEEL_PX)


func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if _playing:
		if e.is_action_pressed(&"ui_accept") or e.is_action_pressed(&"ui_cancel"):
			_finish()
			get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()
		return
	var to := _step_target(e)
	if to >= 0:
		get_viewport().set_input_as_handled()
		pick(mini(to, _items.size() - 1))


## Kamień, do którego prowadzi klawisz / pad; −1 – to nie jest klawisz przewijania.
func _step_target(e: InputEvent) -> int:
	var now := clampi(_reached, 0, _items.size() - 1)
	var from := picked if picked >= 0 else now
	if e.is_action_pressed(&"ui_right", true):
		return from + 1 if picked >= 0 else from
	if e.is_action_pressed(&"ui_left", true):
		return maxi(0, from - 1)
	if e.is_action_pressed(&"ui_page_down", true):
		return from + ShareTrackChartV1.PER_SHEET
	if e.is_action_pressed(&"ui_page_up", true):
		return maxi(0, from - ShareTrackChartV1.PER_SHEET)
	if e.is_action_pressed(&"ui_home"):
		return 0
	return now if e.is_action_pressed(&"ui_end") else -1


func _go_back() -> void:
	AudioHub.play("ui_back")
	back_pressed.emit()
