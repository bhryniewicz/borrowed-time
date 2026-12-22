# CharStoneRow – rząd kamieni postaci na dole ekranu wyboru postaci (21.12.2026, życzenie autora): jeden kamień na
# postać, prostokąt wyższy niż szerszy, ścięte rogi. Kamień = kamień pola bębna automatu (wycinek `side_panel_v6_top`
# ze slotu `reel_i`, jak PerkStrip / ReelGrid), przyciemniony mnożnikiem; na nim glif postaci (`char_glyph_<id>`:
# klucz, tasak, krzyż, trzy karty, zegar). Postać zablokowana – kamień prawie czarny i duży znak zapytania
# (`char_glyph_unknown`). Wybór tylko klikiem w kamień (sygnał `picked`) – bez strzałek.
# Wybrany kamień = samo podświetlenie w kolorze światła postaci (CharEnterFx.COL `glow`; autor 23.12.2026: bez ramek):
# ciasna jasna obwódka światła tuż przy kamieniu (`char_stone_glow_rim`) i szeroka miękka poświata
# (`char_stone_glow_soft`), lekko pulsująca. Najechany – słabsza wersja tej samej poświaty. „Ogranicz ruch” – od razu
# i bez pulsu. Nic nie liczy.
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
const SOFT_MIX := 0.35  # domieszka ciemniejszego koloru postaci w szerokiej poświacie
const PULSE_S := 2.2
const PULSE := 0.22  # o tyle przygasa w pulsie
const LIT := 1.18  # rozjaśnienie wybranego kamienia
const FADE_S := 0.12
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


func select(i: int) -> void:
	_sel = i
	_redraw()


## Docelowa siła poświaty kamienia `i`.
func _glow_to(i: int) -> float:
	if i == _sel:
		return 1.0
	return GLOW_HOVER if i == _hover and _pickable(i) else 0.0


func _process(delta: float) -> void:
	_clock += delta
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
		if _glow[i] <= 0.0:
			continue
		var c := CharEnterFx.colors(str((_items[i] as Dictionary).get("id", "")))
		var rim: Color = c["glow"]
		var at := _tiles[i].position - Vector2.ONE * GLOW_PAD
		draw_texture(UiAssets.texture(SOFT_ID), at, Color(rim.lerp(c["main"], SOFT_MIX), _glow[i] * pulse * GLOW))
		draw_texture(UiAssets.texture(RIM_ID), at, Color(rim, _glow[i] * lerpf(1.0, pulse, 0.4) * GLOW))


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
	t.draw_colored_polygon(_chamfer(Rect2(SHADOW, outer.size), CHAMFER + OUTLINE), Color(Pal.INK, 1.0 - _glow[i]))
	t.draw_colored_polygon(_chamfer(outer, CHAMFER + OUTLINE), Pal.VOID)
	var inner := outer.grow(-OUTLINE)
	var pts := _chamfer(inner, CHAMFER)
	var tint := Color.WHITE.lerp(Pal.VOID_DEEP, DIM_IDLE if unlocked else DIM_LOCKED)
	var lit := lerpf(1.0, LIT, _glow[i])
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
