# KURS UDZIAŁÓW – propozycja alternatywnego meta-postępu (pomysł autora 23.12.2026): zamiast kupowania perków udziały
# z kolejnych zleceń podnoszą kurs firmy, a kolejne progi same odblokowują Maszyny, druki, symbole, ludzi i Kręgi.
# Podpięty w main.gd (dane: snapshot `share_track`, ShareTrackSystem). Sam niczego nie zapisuje i nie woła GameAPI –
# zgłasza `back_pressed` i `caught_up`. Sonda: tests/scenes/share_track_probe.tscn.
#   setup({"shares": 240, "seen": 140, "variant": &"a",
#          "track": [{at, items: [{id, kind, icon, name_key, desc_key}, …]}, …]})  – `items` może być puste
# Układ (v2, uwagi autora 24.12.2026): jeden druk na cały ekran. Papier milimetrowy w jego polu przesuwa się po
# skosie razem z linią, która tylko rośnie – im dalej, tym wyżej i stromiej, a kadr zawsze jedzie za nią. Na dole
# zwykła oś przewijania. Próg odblokowuje 1–3 rzeczy naraz (karteczki przy jednym punkcie), część poziomów
# – nic. Wariant `b`: ten sam druk mniejszy, z tyłu ilustracja i kwit z liczbą udziałów.
# Wejście: linia dorysowuje się od `seen` do `shares`, kolejne pieczątki dobijają się po drodze (klik / Enter / Esc –
# od razu koniec). Obsługa: kółko, przeciąganie papieru albo osi; strzałki / pad – kamień po kamieniu,
# PageUp / PageDown – cały kadr, Home / End – początek i bieżący kurs, Esc – wróć.
# „Ogranicz ruch”: od razu stan końcowy, przewijanie bez wygładzania.
class_name ShareTrackScreen
extends Control

signal back_pressed
## Animacja dobiegła bieżącego kursu – od teraz to on jest „ostatnio widziany”.
signal caught_up(shares: int)

const BACKDROP := preload("res://shaders/share_track_backdrop.gdshader")
const LOW_ART := &"menu_office"
const HIGH_ART := &"summary_bg_win"
const VARIANT_B := &"b"
const FULL := Rect2()  # odsunięcie druku od brzegów ekranu: lewa, góra / prawa, dół
const INSET_B := Rect2(64, 112, 64, 14)
const BOARD_EDGE := Vector4(60, 80, 60, 60)  # brzegi druku, które się nie rozciągają: lewy, górny, prawy, dolny
const HEAD_H := Vector2(136, 82)  # góra pola wykresu: pod tytułem (A), pod samym paskiem (B)
const FOOT_H := 126.0
const FIELD_X := Vector2(44, 22)
const BAND_X := 40.0
const BAND_DY := 12.0  # pasek dużego druku leży niżej niż na małych (gen_share_track.py: BAND)
const TITLE_PX := 58
const TITLE_Y := Vector2(60, 66)  # góra i wysokość wiersza tytułu
const FRAME_W := 2.0
const NOTE_GAP: Array[float] = [44.0, 58.0]  # karteczka nad linią, na zmianę niżej i wyżej
const NOTE_ROOM := 24.0  # pinezka i oddech nad najwyższą karteczką
const LINE_ROOM := 26.0  # tyle zostaje pod linią w lewym dolnym rogu pola
const PEN_TIP := Vector2(8, 8)
const PER_PAGE := 7  # karteczek na kadr (PageUp / PageDown)
const AXIS_GAP := Vector2(34, 26)  # oś od przycisku „wróć” i od prawego brzegu pola
const QUOTE := Vector2(470, 170)
const QUOTE_AT := Vector2(18, 16)  # w lewym górnym rogu pola: nad linią jest tu zawsze pusto
const CARD_AT := Vector2(22, 18)  # od prawego dolnego rogu pola: pod linią jest tu zawsze pusto
const WHEEL_PX := 280.0
const FOLLOW := 9.0  # jak szybko kamera dogania cel (1/s)
const ENTER_WAIT_S := 0.45
const DRAW_PX_S := 620.0  # tempo rysowania linii
const DRAW_MAX_S := 7.0  # przy długiej drodze linia pędzi szybciej
const STRIKE_GAP_S := 0.34  # karteczki jednego progu dobijają się po kolei
const STRIKE_HOLD_S := 0.42  # linia czeka na ostatnią pieczątkę progu
const SHAKE: Array[Vector2] = [Vector2(1, 8), Vector2(-3, -5), Vector2(2, 3), Vector2(-1, -1), Vector2.ZERO]
const SHAKE_SOFT := 0.35  # pinezka trzęsie słabiej niż pieczątka
const SHAKE_STEP_S := 0.03
const Z_NOTE := 2  # wskazana karteczka: +1 (ShareTrackNote.set_hot)
const Z_PEN := 4
const Z_HUD := 10
const Z_CARD := 30
const PEN_WOBBLE := 2.5  # stopnie

var picked := -1
var _shares := 0
var _seen := 0
var _levels: Array = []
var _items: Array = []  # wszystkie rzeczy po kolei – numer = numer karteczki
var _stone: Array[int] = []  # do którego kamienia należy rzecz
var _reached := 0  # ile kamieni osiągniętych
var _shake := Vector2.ZERO
var _shake_tw: Tween
var _cam := 0.0
var _goal := 0.0
var _drag := false
var _playing := false
var _tw: Tween
var _variant := &"a"
var _back_mat: ShaderMaterial
var _board: NinePatchRect
var _head: Control
var _field: Control
var _paper: Control
var _frame: Control
var _back: ArrowButton
var _quote: Control
var _world: Control
var _chart: ShareTrackChart
var _strings: Control
var _notes: Array[ShareTrackNote] = []
var _desk: Control
var _pen: TextureRect
var _axis: ShareTrackAxis
var _num: Label
var _left: Label
var _card: ShareTrackCard


func setup(args: Dictionary) -> void:
	_levels = args.get("track", [])
	var k := 0
	for l: Dictionary in _levels:
		for it: Dictionary in l["items"]:
			_items.append(it)
			_stone.append(k)
		k += int(not (l["items"] as Array).is_empty())
	_shares = int(args.get("shares", 0))
	_seen = clampi(int(args.get("seen", _shares)), 0, _shares)
	_variant = StringName(str(args.get("variant", "a")))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	if _variant == VARIANT_B:
		_build_backdrop()
	else:
		var under := LevelPaper.rect(Rect2(), Pal.VOID)  # spod oderwanych brzegów druku
		under.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(under)
	_build_board()
	_build_world()
	_build_hud()
	resized.connect(_layout)
	_set_ink(_chart.x_of(_seen), false)
	_layout()
	if _seen == _shares or Settings.reduce_motion:
		_finish()
		_cam = _goal
		_place()
	else:
		_play()


# --- budowa ---

func _build_backdrop() -> void:
	var bg := LevelPaper.art(UiAssets.texture(LOW_ART, Vector2i(1920, 1080)), Rect2())
	bg.name = "Backdrop"
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back_mat = ShaderMaterial.new()
	_back_mat.shader = BACKDROP
	_back_mat.set_shader_parameter(&"high_tex", UiAssets.texture(HIGH_ART, Vector2i(1920, 1080)))
	_back_mat.set_shader_parameter(&"tint", Pal.VOID)
	bg.material = _back_mat
	add_child(bg)


func _build_board() -> void:
	_board = NinePatchRect.new()
	_board.name = "Board"
	_board.texture = UiAssets.texture(&"share_board", Vector2i(1920, 1080))
	_board.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_board.patch_margin_left = int(BOARD_EDGE.x)
	_board.patch_margin_top = int(BOARD_EDGE.y)
	_board.patch_margin_right = int(BOARD_EDGE.z)
	_board.patch_margin_bottom = int(BOARD_EDGE.w)
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_board)
	_head = Control.new()  # napisy nagłówka, układ w `_layout_head`
	_head.name = "Head"
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_head)
	_field = Control.new()
	_field.name = "Field"
	_field.clip_contents = true
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_field)
	_paper = Control.new()
	_paper.name = "Grid"
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_paper.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_paper.draw.connect(_draw_paper)
	_field.add_child(_paper)


func _build_world() -> void:
	_desk = Control.new()  # pióro leży na druku: wystaje poza pole wykresu, ale znika za jego bokami
	_desk.name = "Desk"
	_desk.z_index = Z_PEN
	_desk.clip_contents = true
	_desk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world = Control.new()
	_world.name = "World"
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field.add_child(_world)
	var at: Array[int] = []
	var counts: Array[int] = []
	for l: Dictionary in _levels:
		at.append(int(l["at"]))
		counts.append((l["items"] as Array).size())
	_chart = ShareTrackChart.new()
	_chart.name = "Chart"
	_world.add_child(_chart)
	_chart.setup(at, counts)
	_strings = Control.new()
	_strings.name = "Strings"
	_strings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strings.draw.connect(_draw_strings)
	_world.add_child(_strings)
	var pad := Control.new()  # jedna warstwa karteczek
	pad.name = "Notes"
	pad.z_index = Z_NOTE
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.add_child(pad)
	for i in _items.size():
		var n := ShareTrackNote.new()
		n.setup(i, _items[i])
		n.position = _note_at(i)
		n.pointed.connect(_on_note)
		n.struck.connect(_on_struck)
		pad.add_child(n)
		_notes.append(n)
	add_child(_desk)
	_pen = UiAssets.boxed(&"share_pen", Vector2(UiAssets.frame_size(&"share_pen")))
	_pen.name = "Pen"
	_pen.pivot_offset = PEN_TIP
	_desk.add_child(_pen)


## Karteczki jednego progu stoją obok siebie, wyśrodkowane nad punktem, schodkami równolegle do linii.
func _note_at(i: int) -> Vector2:
	var k := _stone[i]
	var p := _chart.mile(k)
	var dx := (i - _stone.find(k) - (_stone.count(k) - 1) * 0.5) * ShareTrackChart.NOTE_PITCH
	return p + Vector2(dx - ShareTrackNote.SIZE.x * 0.5,
		-dx * _chart.slope(p.x) - ShareTrackNote.SIZE.y - NOTE_GAP[k % NOTE_GAP.size()])


func _build_hud() -> void:
	_frame = Control.new()
	_frame.name = "Frame"
	_frame.z_index = Z_PEN - 1
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.draw.connect(func() -> void:
		_frame.draw_rect(Rect2(Vector2.ZERO, _frame.size), Pal.SCAB, false, FRAME_W))
	add_child(_frame)
	if _variant == VARIANT_B:
		ScreenBanner.attach(self, "UI_SHARES_TITLE")
		_build_quote()
	_axis = ShareTrackAxis.new()
	var miles: Array[float] = []
	var bare: Array[float] = []
	for i in _levels.size():
		(miles if _chart.stones.has(i) else bare).append(_unit(_chart.level_x(i)))
	_axis.setup(miles, bare)
	_axis.z_index = Z_PEN - 1  # pióro może na niej leżeć
	_axis.scrubbed.connect(func(u: float) -> void: _scroll_to(u * _chart.end_x()))
	add_child(_axis)
	_back = ArrowButton.back()
	_back.z_index = Z_HUD
	_back.pressed.connect(_go_back)
	add_child(_back)


## Kwit z liczbą udziałów – tylko wariant B.
func _build_quote() -> void:
	_quote = StaffFileBits.paper(&"share_quote", QUOTE)
	_quote.name = "Quote"
	_quote.z_index = Z_HUD
	add_child(_quote)
	StaffFileBits.band(_quote, QUOTE.x, tr("UI_SHARES_QUOTE_NO"), 38.0)
	var ic := UiAssets.boxed(&"icon_shares", Vector2(66, 66))
	ic.position = Vector2(36, 68)
	_quote.add_child(ic)
	_num = StaffFileBits.put(_quote, StaffFileBits.typed("", 44, Pal.VOID, true), Rect2(108, 64, 156, 74))
	_num.name = "Number"
	StaffFileBits.put(_quote, StaffFileBits.typed(tr("UI_SHARES_TO_NEXT"), 21, Pal.VOID), Rect2(288, 62, 166, 28))
	_left = StaffFileBits.put(_quote, StaffFileBits.typed("", 36, Pal.BLOOD, true), Rect2(288, 90, 166, 48))
	_left.name = "ToNext"


# --- układ ---

func _layout() -> void:
	var m := INSET_B if _variant == VARIANT_B else FULL
	var r := Rect2(m.position, size - m.position - m.size)
	_board.position = r.position
	_board.size = r.size
	_layout_head(r.size.x)
	var top := HEAD_H.y if _variant == VARIANT_B else HEAD_H.x
	_field.position = r.position + Vector2(FIELD_X.x, top)
	_field.size = r.size - Vector2(FIELD_X.x + FIELD_X.y, top + FOOT_H)
	_paper.size = _field.size
	_desk.position.x = _field.position.x
	_desk.size = Vector2(_field.size.x, size.y)
	_frame.position = _field.position
	_frame.size = _field.size
	var end := _field.position + _field.size
	var d := _back.diameter()
	_back.position = Vector2(_field.position.x, end.y + (FOOT_H - 12.0 - d) * 0.5).round()
	_axis.position = Vector2(_back.position.x + d + AXIS_GAP.x, _back.position.y + (d - ShareTrackAxis.H) * 0.5)
	_axis.size = Vector2(end.x - AXIS_GAP.y - _axis.position.x, ShareTrackAxis.H)
	if _quote != null:
		_quote.position = _field.position + QUOTE_AT
	_goal = _clamp_cam(_chart.ink_x)
	_cam = _goal
	_place()


## Pasek firmy i tytuł drukowany gotykiem na papierze (w wariancie B tytuł niesie sztandar).
func _layout_head(w: float) -> void:
	for c in _head.get_children():
		c.queue_free()
	_head.position = Vector2(0, BAND_DY)
	StaffFileBits.band(_head, w, tr("UI_SHARES_TITLE" if _variant == VARIANT_B else "UI_SHARES_QUOTE_NO"), BAND_X)
	if _variant == VARIANT_B:
		return
	var t := UiBits.label(ScreenBanner.title_case(tr("UI_SHARES_TITLE")), &"LabelPlaque", Pal.VOID)
	t.name = "Title"
	t.add_theme_font_override(&"font", ScreenBanner.title_font())
	t.add_theme_font_size_override(&"font_size", TITLE_PX)
	StaffFileBits.put(_head, t, Rect2(0, TITLE_Y.x - BAND_DY, w, TITLE_Y.y), HORIZONTAL_ALIGNMENT_CENTER)


## Papier milimetrowy: kafel bez szwu przesunięty o tyle, co świat – jedzie razem z linią.
func _draw_paper() -> void:
	_paper.draw_texture_rect_region(UiAssets.texture(&"share_grid", Vector2i(1600, 1200)),
		Rect2(Vector2.ZERO, _paper.size), Rect2(-_world.position, _paper.size))


# --- kurs ---

## Miejsce na torze jako ułamek 0…1.
func _unit(x: float) -> float:
	return x / _chart.end_x()


## Kurs doszedł do `x`: linia, pióro, liczby i stan karteczek.
func _set_ink(x: float, animate: bool) -> void:
	_chart.set_ink(x)
	_place_pen()
	_reached = _chart.stone_at(x) + 1
	_show_value(_chart.shares_at(x))
	for i in _notes.size():
		_notes[i].set_state(_state_of(i), animate, (i - _stone.find(_stone[i])) * STRIKE_GAP_S)
	_strings.queue_redraw()


func _show_value(v: int) -> void:
	if _quote == null:
		return
	_num.text = ShareTrackNote.num(v)
	_left.text = ShareTrackNote.num(_chart.thresholds[_chart.stones[_reached]] - v) if _reached < _chart.stones.size() \
		else tr("UI_SHARES_ALL")


func _state_of(i: int) -> ShareTrackNote.State:
	if _stone[i] < _reached:
		return ShareTrackNote.State.DONE
	return ShareTrackNote.State.NEXT if _stone[i] == _reached else ShareTrackNote.State.FAR


## Linia rysuje się od progu do progu i przy każdym staje, aż dobiją się wszystkie jego karteczki.
func _play() -> void:
	_playing = true
	var from := _chart.x_of(_seen)
	var to := _chart.x_of(_shares)
	var speed := maxf(DRAW_PX_S, (to - from) / DRAW_MAX_S)
	_tw = create_tween()
	_tw.tween_interval(ENTER_WAIT_S)
	for k in range(_chart.stone_at(from) + 1, _chart.stone_at(to) + 1):
		var x := _chart.mile(k).x
		_tw.tween_method(_draw_to, from, x, (x - from) / speed).set_trans(Tween.TRANS_SINE)
		_tw.tween_interval((_stone.count(k) - 1) * STRIKE_GAP_S + STRIKE_HOLD_S)
		from = x
	if to > from:
		_tw.tween_method(_draw_to, from, to, (to - from) / speed).set_trans(Tween.TRANS_SINE)
	_tw.tween_interval(STRIKE_HOLD_S)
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


## Uderzenie w papier: cały druk w polu podskakuje – przy pinezce lekko, przy pieczątce mocniej.
func _on_struck(hard: bool) -> void:
	AudioHub.play("stamp_hit" if hard else "ui_lock")
	if _shake_tw != null and _shake_tw.is_valid():
		_shake_tw.kill()
	_shake_tw = create_tween()
	for d in SHAKE:
		_shake_tw.tween_callback(_jolt.bind(d if hard else (d * SHAKE_SOFT).round()))
		_shake_tw.tween_interval(SHAKE_STEP_S)


func _jolt(d: Vector2) -> void:
	_shake = d
	_place()


## Nitka od karteczki do punktu na linii.
func _draw_strings() -> void:
	_strings.draw_set_transform(-_strings.position)
	for i in _notes.size():
		var p := _chart.mile(_stone[i])
		if absf(p.x - _cam) > _field.size.x * 0.5 + ShareTrackNote.SIZE.x * 2.0:
			continue
		var top := _notes[i].position + Vector2(ShareTrackNote.SIZE.x * 0.5, ShareTrackNote.SIZE.y - 6.0)
		if _notes[i].state == ShareTrackNote.State.DONE:
			_strings.draw_line(top, p, Pal.SCAB, 3.0, true)
			continue
		_strings.draw_dashed_line(top, p, Pal.FLESH_DARK, 2.0, 8.0)
		_strings.draw_circle(p, ShareTrackChart.DOT, Pal.BONE, true, -1.0, true)
		_strings.draw_circle(p, ShareTrackChart.DOT, Pal.FLESH_DARK, false, 3.0, true)


# --- kamera ---

func _clamp_cam(x: float) -> float:
	var half := _field.size.x * 0.5
	return clampf(x, half, maxf(half, _chart.end_x() - half))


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


## Kadr na `_cam`: linia zawsze przechodzi przez środek pola, więc papier zjeżdża w dół, gdy kurs rośnie.
func _place() -> void:
	var half := _field.size.x * 0.5
	_world.position = Vector2(half - _cam, _line_y() - _chart.trend(_cam)).round() + _shake
	var view := Rect2(-_world.position, _field.size)
	_paper.queue_redraw()
	_chart.look(view)
	_strings.position = view.position
	_strings.size = view.size
	_strings.queue_redraw()
	_place_pen()
	if _back_mat != null:
		_back_mat.set_shader_parameter(&"climb", clampf(_cam / _chart.end_x(), 0.0, 1.0))
	_axis.show_state(_unit(_chart.ink_x), Vector2(_unit(_cam - half), _unit(_cam + half)))


func _place_pen() -> void:
	_pen.position = Vector2(0, _field.position.y) + _world.position + _chart.point_at(_chart.ink_x) - PEN_TIP


## Wysokość linii na środku pola: tak, żeby po prawej zmieściła się najwyższa karteczka, a po lewej – sama linia.
func _line_y() -> float:
	var half := _field.size.x * 0.5
	var k := _chart.slope(_cam)
	var top := ShareTrackNote.SIZE.y + NOTE_GAP[1] + NOTE_ROOM + k * (half - ShareTrackNote.SIZE.x * 0.5)
	return (top + _field.size.y - LINE_ROOM - k * half) * 0.5


# --- wskazanie ---

func note(i: int) -> ShareTrackNote:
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
		_scroll_to(_notes[i].position.x + ShareTrackNote.SIZE.x * 0.5)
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
	var k := _stone[i]
	var with := PackedStringArray()
	for j in _items.size():
		if _stone[j] == k and j != i:
			with.append(ShareTrackNote.short_name(_items[j]))
	_card = ShareTrackCard.make(i, _items[i], _notes[i].state == ShareTrackNote.State.DONE,
		"%d / %d" % [k + 1, _chart.stones.size()], with)
	_card.z_index = Z_CARD
	_card.position = (_field.position + _field.size - CARD_AT - ShareTrackCard.SIZE).round()
	add_child(_card)
	_card.enter()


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
	var now := _stone.find(mini(_reached, _chart.stones.size() - 1))  # pierwsza rzecz następnego progu
	var from := picked if picked >= 0 else now
	if e.is_action_pressed(&"ui_right", true):
		return from + 1 if picked >= 0 else from
	if e.is_action_pressed(&"ui_left", true):
		return maxi(0, from - 1)
	if e.is_action_pressed(&"ui_page_down", true):
		return from + PER_PAGE
	if e.is_action_pressed(&"ui_page_up", true):
		return maxi(0, from - PER_PAGE)
	if e.is_action_pressed(&"ui_home"):
		return 0
	return now if e.is_action_pressed(&"ui_end") else -1


func _go_back() -> void:
	AudioHub.play("ui_back")
	back_pressed.emit()
