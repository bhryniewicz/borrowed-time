# CharStoneRow – rząd kamieni postaci na dole ekranu wyboru postaci (21.12.2026, życzenie autora): jeden kamień na
# postać, prostokąt wyższy niż szerszy, ścięte rogi. Kamień = kamień pola bębna automatu (wycinek `side_panel_v6_top`
# ze slotu `reel_i`, jak PerkStrip / ReelGrid), przyciemniony mnożnikiem; na nim glif postaci (`char_glyph_<id>`:
# komputer, działo z gazem, detektor, trzy karty, zegarek). Postać zablokowana – kamień prawie czarny i duży znak
# zapytania (`char_glyph_unknown`). Wybór tylko klikiem w kamień (sygnał `picked`) – bez strzałek.
# Wybrany kamień = samo podświetlenie w kolorze światła postaci (CharEnterFx.COL `glow`; autor 23.12.2026: bez ramek):
# ciasna jasna obwódka światła tuż przy kamieniu (`char_stone_glow_rim`) i szeroka miękka poświata
# (`char_stone_glow_soft`), lekko pulsująca. Najechany – słabsza wersja tej samej poświaty. „Ogranicz ruch” – od razu
# i bez pulsu. Zmiana postaci: światło przebiega po kamieniach od starego do nowego, wybrany kamień ugina się i
# odskakuje. `enter()` – kamienie wyskakują kolejno spod krawędzi ekranu. Nic nie liczy.
class_name CharStoneRow
extends Control

signal picked(index: int)
signal hovered(index: int)  # -1 – kursor zszedł z kamienia

const STONE := Vector2(104, 132)
const GAP := 24
const CHAMFER := 12.0
const OUTLINE := 2.0
const SHADOW := Vector2(5, 5)
const RIM_ID := &"char_stone_glow_rim"
const SOFT_ID := &"char_stone_glow_soft"
const GLOW_PAD := 56.0  # px poświaty wokół kamienia (gen_char_begin.py)
const GLOW := 0.75  # siła poświaty (autor 23.12.2026: lekko słabsza)
const GLOW_HOVER := 0.45  # siła przy najechaniu (wybrany = 1)
const RIM_DIM := 0.25  # światło postaci przygaszone domieszką `void` (autor 28.12.2026: mniej jaskrawa obramówka)
const SOFT_MIX := 0.35  # domieszka ciemniejszego koloru postaci w szerokiej poświacie
const PULSE_S := 2.2
const PULSE := 0.22  # o tyle przygasa w pulsie
const LIT := 1.18  # rozjaśnienie wybranego kamienia
const FADE_S := 0.12
const RUN_STEP := 0.05  # światło na kolejnym kamieniu
const RUN_S := 0.22  # błysk jednego kamienia
const RUN_GLOW := 0.6
const PRESS_SCALE := 0.88
const PRESS_S := 0.32
const RISE_DY := 190.0  # wejście na ekran: spod dolnej krawędzi
const RISE_S := 0.32
const RISE_STEP := 0.045
const GLYPH := 84.0
const STONE_ID := &"side_panel_v6_top"
const STONE_SLOTS := 9
const DIM_IDLE := 0.2  # przyciemnienie kamienia (lerp bieli do `void-deep`)
const DIM_LOCKED := 0.86
const GLYPH_PREFIX := "char_glyph_"
const UNKNOWN_ID := &"char_glyph_unknown"

## `false` – zablokowany kamień nie wygląda na klikalny (strzałka kursora, bez poświaty).
var locked_pickable := true

var _glow: Array[float] = []  # bieżąca siła poświaty każdego kamienia
var _clock := 0.0
var _run_t := INF  # czas od zmiany postaci (przebieg światła)
var _run_from := 0
var _press_tw: Tween
var _items: Array = []  # [{id, unlocked}]
var _sel := 0
var _hover := -1
var _stone: Texture2D
var _tiles: Array[Control] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # kamień = ilustracja panelu


func _ready() -> void:
	_stone = UiAssets.texture(STONE_ID) if UiAssets.has(STONE_ID) else null


## Szerokość całego rzędu (px) dla `n` kamieni.
static func row_width(n: int) -> float:
	return n * (STONE.x + OUTLINE * 2.0) + maxi(0, n - 1) * GAP


## Wysokość pola rzędu (kamień z obrysem i cieniem).
static func row_height() -> float:
	return STONE.y + OUTLINE * 2.0 + SHADOW.y


func set_items(items: Array, selected: int) -> void:
	_items = items
	_sel = selected
	for t in _tiles:
		t.queue_free()
	_tiles.clear()
	size = Vector2(row_width(items.size()), row_height())
	custom_minimum_size = size
	_glow.clear()
	for i in items.size():
		_glow.append(1.0 if i == selected else 0.0)  # wejście na ekran – już świeci
		var t := Control.new()
		t.name = "Stone_%s" % str((items[i] as Dictionary).get("id", i))
		t.mouse_filter = Control.MOUSE_FILTER_STOP
		t.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _pickable(i) else Control.CURSOR_ARROW
		t.position = Vector2(i * (STONE.x + OUTLINE * 2.0 + GAP), 0)
		t.size = Vector2(STONE.x + OUTLINE * 2.0 + SHADOW.x, row_height())
		t.draw.connect(_draw_tile.bind(t, i))
		t.mouse_entered.connect(func() -> void: _set_hover(i))
		t.mouse_exited.connect(_on_exit.bind(i))
		t.gui_input.connect(_on_input.bind(i))
		add_child(t)
		_tiles.append(t)


func _pickable(i: int) -> bool:
	return locked_pickable or bool((_items[i] as Dictionary).get("unlocked", false))


## Zaznacza kamień `i`; `dir` ≠ 0 – ze światłem biegnącym od poprzedniego (przy zawinięciu listy bez przebiegu).
func select(i: int, dir := 0) -> void:
	_run_from = _sel
	_sel = i
	_run_t = 0.0 if signi(i - _run_from) == dir and dir != 0 and not Settings.reduce_motion else INF
	if dir != 0 and not Settings.reduce_motion:
		_press(i)
	_redraw()


## Wejście na ekran: kamienie wyskakują po kolei spod dolnej krawędzi.
func enter() -> void:
	if Settings.reduce_motion:
		return
	for i in _tiles.size():
		_tiles[i].position.y = RISE_DY
		var tw := _tiles[i].create_tween()
		tw.tween_property(_tiles[i], "position:y", 0.0, RISE_S).set_delay(i * RISE_STEP) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _press(i: int) -> void:
	if _press_tw != null and _press_tw.is_running():
		_press_tw.kill()
		for t in _tiles:
			t.scale = Vector2.ONE
	var tile := _tiles[i]
	tile.pivot_offset = STONE * 0.5 + Vector2.ONE * OUTLINE
	tile.scale = Vector2.ONE * PRESS_SCALE
	_press_tw = tile.create_tween()
	_press_tw.tween_property(tile, "scale", Vector2.ONE, PRESS_S).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)


## Siła poświaty z przebiegiem światła po kamieniach między starym a nowym.
func _light(i: int) -> float:
	var step := absi(i - _run_from)
	var between := (i > mini(_sel, _run_from)) and (i < maxi(_sel, _run_from))
	if _run_t == INF or not between:
		return _glow[i]
	var k := clampf((_run_t - step * RUN_STEP) / RUN_S, 0.0, 1.0)
	return maxf(_glow[i], RUN_GLOW * sin(PI * k))


## Docelowa siła poświaty kamienia `i`.
func _glow_to(i: int) -> float:
	if i == _sel:
		return 1.0
	return GLOW_HOVER if i == _hover and _pickable(i) else 0.0


func _process(delta: float) -> void:
	_clock += delta
	if _run_t != INF:
		_run_t += delta
		_redraw()
		if _run_t > _tiles.size() * RUN_STEP + RUN_S:
			_run_t = INF
	for i in _glow.size():
		var to := _glow_to(i)
		if is_equal_approx(_glow[i], to):
			continue
		_glow[i] = to if Settings.reduce_motion else move_toward(_glow[i], to, delta / FADE_S)
		_tiles[i].queue_redraw()
	queue_redraw()  # puls wybranego


## Poświaty rysuje rząd (pod wszystkimi kamieniami), żeby nie kładły się na sąsiadach.
func _draw() -> void:
	if not UiAssets.has(RIM_ID) or not UiAssets.has(SOFT_ID):
		return
	var pulse := 1.0
	if not Settings.reduce_motion:
		pulse -= PULSE * (0.5 - 0.5 * cos(_clock * TAU / PULSE_S))
	for i in _tiles.size():
		var lit := _light(i)
		if lit <= 0.0:
			continue
		var c := CharEnterFx.colors(str((_items[i] as Dictionary).get("id", "")))
		var rim := Color(c["glow"]).lerp(Pal.VOID, RIM_DIM)
		var at := _tiles[i].position - Vector2.ONE * GLOW_PAD
		draw_texture(UiAssets.texture(SOFT_ID), at, Color(rim.lerp(c["main"], SOFT_MIX), lit * pulse * GLOW))
		draw_texture(UiAssets.texture(RIM_ID), at, Color(rim, lit * lerpf(1.0, pulse, 0.4) * GLOW))


func selected() -> int:
	return _sel


func tiles() -> Array[Control]:
	return _tiles


func _set_hover(i: int) -> void:
	_hover = i
	_redraw()
	hovered.emit(i)


func _on_exit(i: int) -> void:
	if _hover == i:
		_set_hover(-1)


func _redraw() -> void:
	for t in _tiles:
		t.queue_redraw()


func _on_input(e: InputEvent, i: int) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		picked.emit(i)


static func _chamfer(r: Rect2, c: float) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	return PackedVector2Array([Vector2(a.x + c, a.y), Vector2(b.x - c, a.y), Vector2(b.x, a.y + c),
		Vector2(b.x, b.y - c), Vector2(b.x - c, b.y), Vector2(a.x + c, b.y), Vector2(a.x, b.y - c),
		Vector2(a.x, a.y + c)])


func _draw_tile(t: Control, i: int) -> void:
	var it: Dictionary = _items[i]
	var unlocked := bool(it.get("unlocked", false))
	var outer := Rect2(Vector2.ZERO, STONE + Vector2.ONE * OUTLINE * 2.0)
	t.draw_colored_polygon(_chamfer(Rect2(SHADOW, outer.size), CHAMFER + OUTLINE), Color(Pal.INK, 1.0 - _light(i)))
	t.draw_colored_polygon(_chamfer(outer, CHAMFER + OUTLINE), Pal.VOID)
	var inner := outer.grow(-OUTLINE)
	var pts := _chamfer(inner, CHAMFER)
	var tint := Color.WHITE.lerp(Pal.VOID_DEEP, DIM_IDLE if unlocked else DIM_LOCKED)
	var lit := lerpf(1.0, LIT, _light(i))
	tint = Color(tint.r * lit, tint.g * lit, tint.b * lit)
	if _stone != null:
		var src := SidePanelSlots.rect("reel_%d" % (i % STONE_SLOTS)).grow(-2.0)
		var tsz := _stone.get_size()
		var uvs := PackedVector2Array()
		for p in pts:
			var fr := (p - inner.position) / inner.size
			uvs.append((src.position + fr * src.size) / tsz)
		t.draw_polygon(pts, PackedColorArray([tint]), uvs, _stone)
	else:
		t.draw_colored_polygon(pts, Pal.PANEL * tint)
	var gid := StringName(GLYPH_PREFIX + str(it.get("id", ""))) if unlocked else UNKNOWN_ID
	if UiAssets.has(gid):
		var tex := UiAssets.texture(gid, Vector2i(int(GLYPH), int(GLYPH)))
		var gsz := Vector2(GLYPH, GLYPH)
		t.draw_texture_rect(tex, Rect2((inner.get_center() - gsz * 0.5).round(), gsz), false)
