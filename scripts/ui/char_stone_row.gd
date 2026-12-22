# CharStoneRow – rząd kamieni postaci na dole ekranu wyboru postaci (21.12.2026, życzenie autora): jeden kamień na
# postać, prostokąt wyższy niż szerszy, ścięte rogi. Kamień = kamień pola bębna automatu (wycinek `side_panel_v6_top`
# ze slotu `reel_i`, jak PerkStrip / ReelGrid), przyciemniony mnożnikiem; na nim glif postaci (`char_glyph_<id>`:
# klucz, tasak, krzyż, trzy karty, zegar). Postać zablokowana – kamień prawie czarny i duży znak zapytania
# (`char_glyph_unknown`). Wybór tylko klikiem w kamień (sygnał `picked`) – bez strzałek.
# Wybrany kamień = mocna rama dookoła (decyzja autora 22.12.2026: ramka zamiast samej poświaty) w kolorze postaci
# (CharEnterFx.COL): `pick_style` 1 – kuta żelazna rama z narożnikami w kolorze postaci, 2 – podwójna rama z ćwiekami
# i delikatnym światłem (aureola `char_stone_halo`). Rama zaciska się na kamieniu od zewnątrz. Najechany – słaba
# poświata. „Ogranicz ruch” – rama i poświata od razu. Nic nie liczy.
class_name CharStoneRow
extends Control

signal picked(index: int)
signal hovered(index: int)  # -1 – kursor zszedł z kamienia

const STONE := Vector2(104, 132)
const GAP := 24
const CHAMFER := 12.0
const OUTLINE := 2.0
const SHADOW := Vector2(5, 5)
const HALO_ID := &"char_stone_halo"
const HALO_PAD := 44.0  # px aureoli wokół kamienia (gen_char_begin.py)
const HALO_SEL := 1.0  # krycie aureoli wybranego (styl 2)
const HALO_HOVER := 0.6
const RING_FROM := 9.0  # px, o tyle dalej zaczyna rama, zanim się zaciśnie
const LIT := 1.03  # rozjaśnienie wybranego kamienia (jak ramka towaru w sklepie)
const FADE_S := 0.12
const GLYPH := 84.0
const STONE_ID := &"side_panel_v6_top"
const STONE_SLOTS := 9
const DIM_IDLE := 0.2  # przyciemnienie kamienia (lerp bieli do `void-deep`)
const DIM_LOCKED := 0.86
const GLYPH_PREFIX := "char_glyph_"
const UNKNOWN_ID := &"char_glyph_unknown"

static var pick_style := 2  # wygląd ramy wybranego – próbki do wyboru autora

## `false` – zablokowany kamień nie wygląda na klikalny (strzałka kursora, bez poświaty).
var locked_pickable := true

var _halo: Array[float] = []  # bieżące krycie poświaty każdego kamienia
var _ring: Array[float] = []  # 0 – brak ramy, 1 – zaciśnięta na kamieniu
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
	set_process(true)
	for t in _tiles:
		t.queue_free()
	_tiles.clear()
	size = Vector2(row_width(items.size()), row_height())
	custom_minimum_size = size
	_halo.clear()
	_ring.clear()
	for i in items.size():
		_halo.append(0.0)
		_ring.append(1.0 if i == selected else 0.0)  # wejście na ekran – rama już stoi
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


## Docelowe krycie poświaty kamienia `i`.
func _halo_to(i: int) -> float:
	if i == _sel:
		return HALO_SEL if pick_style == 2 else 0.0
	return HALO_HOVER if i == _hover and _pickable(i) else 0.0


func _process(delta: float) -> void:
	var busy := false
	for i in _halo.size():
		var to := _halo_to(i)
		var ring := 1.0 if i == _sel else 0.0
		_halo[i] = to if Settings.reduce_motion else move_toward(_halo[i], to, delta / FADE_S)
		if not is_equal_approx(_ring[i], ring):
			# stara rama znika od razu, nowa zaciska się na kamieniu
			_ring[i] = ring if Settings.reduce_motion or ring == 0.0 else move_toward(_ring[i], ring, delta / FADE_S)
			_tiles[i].queue_redraw()
		busy = busy or not is_equal_approx(_halo[i], to) or not is_equal_approx(_ring[i], ring)
	set_process(busy)
	queue_redraw()


## Poświaty rysuje rząd (pod wszystkimi kamieniami), żeby nie kładły się na sąsiadach.
func _draw() -> void:
	if not UiAssets.has(HALO_ID):
		return
	var tex := UiAssets.texture(HALO_ID)
	for i in _tiles.size():
		if _halo[i] > 0.0:
			draw_texture(tex, _tiles[i].position - Vector2.ONE * HALO_PAD, Color(1.0, 1.0, 1.0, _halo[i]))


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
	set_process(true)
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
	var outer := Rect2(Vector2.ZERO, STONE + Vector2.ONE * OUTLINE * 2.0)
	t.draw_colored_polygon(_chamfer(Rect2(SHADOW, outer.size), CHAMFER + OUTLINE), Pal.INK)
	t.draw_colored_polygon(_chamfer(outer, CHAMFER + OUTLINE), Pal.VOID)
	var inner := outer.grow(-OUTLINE)
	var pts := _chamfer(inner, CHAMFER)
	var tint := Color.WHITE.lerp(Pal.VOID_DEEP, DIM_IDLE if unlocked else DIM_LOCKED)
	var lit := LIT if sel else 1.0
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
	if _ring[i] > 0.0:
		_draw_ring(t, outer, str(it.get("id", "")), roundf((1.0 - _ring[i]) * RING_FROM))


## Pierścień szerokości `w` między ściętymi prostokątami; `lit` – krawędzie od światła (lewo, góra), `dim` – reszta.
static func _band(t: Control, r: Rect2, cut: float, w: float, lit: Color, dim: Color) -> void:
	var a := _chamfer(r, cut)
	var b := _chamfer(r.grow(-w), maxf(1.0, cut - w * 0.6))
	for k in a.size():
		var n := (k + 1) % a.size()
		var col := lit if k in [0, 6, 7] else dim
		t.draw_colored_polygon(PackedVector2Array([a[k], a[n], b[n], b[k]]), col)


func _draw_ring(t: Control, stone: Rect2, id: String, out: float) -> void:
	var c := CharEnterFx.colors(id)
	var rim: Color = c["rim"]
	var main: Color = c["main"]
	if pick_style == 2:
		# zewnętrzna rama w kolorze postaci, szczelina, wewnętrzna żelazna; ćwieki na środkach boków i ścięciach
		var r2 := stone.grow(11.0 + out)
		_band(t, r2.grow(1.0), CHAMFER + 11.0, 7.0, Pal.INK, Pal.INK)
		_band(t, r2, CHAMFER + 10.0, 5.0, rim, main)
		_band(t, r2.grow(-5.0), CHAMFER + 7.0, 6.0, Pal.INK, Pal.INK)
		_band(t, r2.grow(-8.0), CHAMFER + 5.0, 3.0, Pal.BONE_SHADE, Pal.FLESH_DARK)
		var m := r2.grow(-3.0)
		var k := 9.0  # środek ścięcia
		for p: Vector2 in [Vector2(m.get_center().x, m.position.y), Vector2(m.get_center().x, m.end.y),
				Vector2(m.position.x, m.get_center().y), Vector2(m.end.x, m.get_center().y), m.position + Vector2(k, k),
				m.end - Vector2(k, k), Vector2(m.end.x - k, m.position.y + k), Vector2(m.position.x + k, m.end.y - k)]:
			_draw_stud(t, p.round(), rim)
		return
	# kuta rama: obrys, żelazo z fazą, na nim kątowniki w kolorze postaci z nitami
	var r := stone.grow(10.0 + out)
	_band(t, r.grow(2.0), CHAMFER + 12.0, 14.0, Pal.INK, Pal.INK)
	_band(t, r, CHAMFER + 10.0, 10.0, Pal.BONE_SHADE, Pal.ASH_LIGHT)
	_band(t, r.grow(-3.0), CHAMFER + 8.0, 7.0, Pal.ASH_LIGHT, Pal.PANEL)
	_band(t, r.grow(-9.0), CHAMFER + 5.0, 2.0, Pal.INK, Pal.INK)
	const ARM := 34.0
	for q in 4:
		var sx := -1.0 if q % 2 == 0 else 1.0
		var sy := -1.0 if q < 2 else 1.0
		var corner := r.get_center() + r.size * 0.5 * Vector2(sx, sy)
		_draw_corner(t, corner, Vector2(-sx, -sy), 3.0, ARM + 3.0, Pal.INK)
		_draw_corner(t, corner, Vector2(-sx, -sy), 0.0, ARM, rim if sy < 0.0 or sx < 0.0 else main)
		_draw_corner(t, corner + Vector2(-sx, -sy) * 4.0, Vector2(-sx, -sy), 0.0, ARM - 8.0, main, 8.0)
		for v: Vector2 in [Vector2(ARM - 7.0, 6.0), Vector2(6.0, ARM - 7.0)]:
			_draw_stud(t, (corner + v * Vector2(-sx, -sy)).round(), Pal.BONE)


## Kątownik na narożniku `at` (kierunek do środka `d`): ramiona `arm`, grubość `w`, ścięty jak kamień; `pad` – zapas.
static func _draw_corner(t: Control, at: Vector2, d: Vector2, pad: float, arm: float, col: Color, w := 13.0) -> void:
	var cut := CHAMFER + 10.0
	var o := at - d * pad
	var full := w + pad * 2.0
	var pts: Array[Vector2] = [Vector2(cut, 0), Vector2(arm, 0), Vector2(arm, full), Vector2(cut + full * 0.42, full),
		Vector2(full, cut + full * 0.42), Vector2(full, arm), Vector2(0, arm), Vector2(0, cut)]
	var out := PackedVector2Array()
	for p in pts:
		out.append(o + p * d)
	t.draw_colored_polygon(out, col)


static func _draw_stud(t: Control, c: Vector2, col: Color) -> void:
	t.draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), Pal.INK)
	t.draw_rect(Rect2(c - Vector2(3, 3), Vector2(6, 6)), col)
	t.draw_rect(Rect2(c - Vector2(3, 3), Vector2(3, 3)), Pal.BONE)
