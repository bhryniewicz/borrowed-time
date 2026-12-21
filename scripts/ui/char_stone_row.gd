# CharStoneRow – rząd kamieni postaci na dole ekranu wyboru postaci (21.12.2026, życzenie autora): jeden kamień na
# postać, prostokąt wyższy niż szerszy, ścięte rogi. Kamień = kamień pola bębna automatu (wycinek `side_panel_v6_top`
# ze slotu `reel_i`, jak PerkStrip / ReelGrid), przyciemniony mnożnikiem; na nim glif postaci (`char_glyph_<id>`:
# klucz, tasak, krzyż, trzy karty, zegar). Postać zablokowana – kamień prawie czarny i duży znak zapytania
# (`char_glyph_unknown`). Wybór tylko klikiem w kamień (sygnał `picked`) – bez strzałek.
# Stany (tylko Pal): zwykły – obrys `void` 2, cień `ink`; najechany – obrys `bone-shade`, kamień uniesiony o
# HOVER_LIFT, jaśniejszy; wybrany – kamień pełnej jasności, obrys `bone` 3, uniesiony o SEL_LIFT, pod nim belka
# `bone`. „Ogranicz ruch” – bez unoszenia (tylko obrys i belka). Nic nie liczy.
# `press_fx` (wejście postaci, CharEnterFx) – wybrany kamień najpierw wciska się w posadzkę (PRESS_DY),
# potem odskakuje w górę do SEL_LIFT.
class_name CharStoneRow
extends Control

signal picked(index: int)
signal hovered(index: int)  # -1 – kursor zszedł z kamienia

const STONE := Vector2(104, 132)
const GAP := 24
const CHAMFER := 12.0
const OUTLINE := 2.0
const SEL_OUTLINE := 3.0
const SHADOW := Vector2(5, 5)
const HOVER_LIFT := 6.0
const SEL_LIFT := 12.0
const PRESS_DY := -5.0  # wciśnięcie poniżej spoczynku (px)
const PRESS_IN_S := 0.05
const PRESS_OUT_S := 0.22
const BAR_H := 6.0
const BAR_GAP := 10.0  # od dolnej krawędzi kamienia (w spoczynku) do belki wybranego
const GLYPH := 84.0
const STONE_ID := &"side_panel_v6_top"
const STONE_SLOTS := 9
const DIM_IDLE := 0.42  # przyciemnienie kamienia (lerp bieli do `void-deep`): zwykły
const DIM_HOVER := 0.22
const DIM_LOCKED := 0.86
const GLYPH_IDLE := 0.78  # jasność glifu niewybranego kamienia
const GLYPH_PREFIX := "char_glyph_"
const UNKNOWN_ID := &"char_glyph_unknown"

## `false` – zablokowany kamień nie wygląda na klikalny (strzałka kursora, bez unoszenia).
var locked_pickable := true

var press_fx := false

var _lift := SEL_LIFT  # uniesienie wybranego kamienia (animowane przy press_fx)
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


## Wysokość pola rzędu (kamień z uniesieniem, obrysem, cieniem i belką).
static func row_height() -> float:
	return SEL_LIFT + STONE.y + OUTLINE * 2.0 + BAR_GAP + BAR_H


func set_items(items: Array, selected: int) -> void:
	_items = items
	_sel = selected
	for t in _tiles:
		t.queue_free()
	_tiles.clear()
	size = Vector2(row_width(items.size()), row_height())
	custom_minimum_size = size
	for i in items.size():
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
	if _press_tw != null:
		_press_tw.kill()
	_lift = SEL_LIFT
	if press_fx and not Settings.reduce_motion:
		_press_tw = create_tween()
		_press_tw.tween_method(_set_lift, HOVER_LIFT, PRESS_DY, PRESS_IN_S)
		_press_tw.tween_method(_set_lift, PRESS_DY, SEL_LIFT, PRESS_OUT_S).set_trans(Tween.TRANS_BACK) \
			.set_ease(Tween.EASE_OUT)
	_redraw()


func _set_lift(v: float) -> void:
	_lift = v
	if _sel < _tiles.size():
		_tiles[_sel].queue_redraw()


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
	var sel := i == _sel
	var hov := i == _hover and not sel
	var lift := 0.0
	if not Settings.reduce_motion:
		lift = _lift if sel else (HOVER_LIFT if hov and _pickable(i) else 0.0)
	var outer := Rect2(Vector2(0, SEL_LIFT - lift), STONE + Vector2.ONE * OUTLINE * 2.0)
	# cień na posadzce zostaje w miejscu spoczynku – uniesiony kamień „odrywa się” od cienia
	var rest := Rect2(Vector2(0, SEL_LIFT), outer.size)
	var shadow := rest.position + Vector2(SHADOW.x, maxf(SHADOW.y, -lift))
	t.draw_colored_polygon(_chamfer(Rect2(shadow, rest.size), CHAMFER + OUTLINE), Pal.INK)
	var edge := Pal.BONE if sel else (Pal.BONE_SHADE if hov else Pal.VOID)
	var ow := SEL_OUTLINE if sel else OUTLINE
	t.draw_colored_polygon(_chamfer(outer, CHAMFER + OUTLINE), edge)
	var inner := outer.grow(-ow)
	var pts := _chamfer(inner, CHAMFER)
	var dim := DIM_LOCKED if not unlocked else (0.0 if sel else (DIM_HOVER if hov else DIM_IDLE))
	var tint := Color.WHITE.lerp(Pal.VOID_DEEP, dim)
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
		var gc := Color.WHITE if sel or hov or not unlocked else Color(GLYPH_IDLE, GLYPH_IDLE, GLYPH_IDLE)
		t.draw_texture_rect(tex, Rect2((inner.get_center() - gsz * 0.5).round(), gsz), false, gc)
	if sel:
		var bar := Rect2(Vector2(CHAMFER, rest.end.y + BAR_GAP), Vector2(outer.size.x - CHAMFER * 2.0, BAR_H))
		t.draw_rect(Rect2(bar.position + Vector2(2, 2), bar.size), Pal.INK)
		t.draw_rect(bar, Pal.BONE)
