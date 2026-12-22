# MenuStoneButton – pozycja menu głównego jako kamienna tabliczka (22.12.2026, życzenie autora: „takie kamienne
# tabliczki jak na wyborze klas, po prostu z napisami”): ten sam kamień, ścięte rogi, obrys `void`, twardy cień
# i czerwona poświata co CharStoneRow; żadnych lampek, nitów ani krwi. `gothic` – napis krojem sztandarów zamiast
# pikselowego. Najechana / fokus: poświata, jaśniejszy kamień i napis `bone`; wciśnięta: 2 px w dół, ciemniejsza;
# nieaktywna: kamień prawie czarny, napis wygaszony. Grafiki `menu_slab_*` – art/menu/gen_menu_buttons.py.
class_name MenuStoneButton
extends MenuItemButton

const SIZE := Vector2(460, 68)
const SIZE_BIG := Vector2(460, 104)
const SLABS := 5
const CHAMFER := CharStoneRow.CHAMFER
const OUTLINE := CharStoneRow.OUTLINE
const DROP := CharStoneRow.SHADOW
const GLOW_CORNER := CharStoneRow.GLOW_PAD + 22.0  # margines 9-slice poświaty kamienia postaci
const DIM_IDLE := 0.2
const DIM_DISABLED := 0.72
const DIM_PRESSED := 0.45
const GLOW_PRESSED := 0.55  # poświata przygasa pod palcem
const GOTHIC_PX := 46
const GOTHIC_CAP := 0.63
const SUB_PX := 16

static var _glow_box: Dictionary = {}

var gothic := false
var _slab: Control


func _init() -> void:
	super()
	_slab = Control.new()
	_slab.name = "Slab"
	_slab.show_behind_parent = true
	_slab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slab.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_slab.draw.connect(_draw_slab)
	add_child(_slab, false, Node.INTERNAL_MODE_FRONT)


func item_size(big: bool) -> Vector2:
	return (SIZE_BIG if big else SIZE) + Vector2.ONE * OUTLINE * 2.0


func _draw() -> void:
	_slab.queue_redraw()
	var r := Rect2(Vector2(0, _dy()), item_size(sub != ""))
	if sub != "":
		r.size.y -= SUB_PX + 14.0
	if gothic:
		_line(ScreenBanner.title_font(), GOTHIC_PX, GOTHIC_CAP, ScreenBanner.title_case(text), r, _ink_color(), 6, 2)
	else:
		var px := get_theme_font_size(&"font_size", &"LabelPlaque")
		var f := _font(&"LabelPlaque", LETTER_SPACING)
		_line(f, px, 0.62, text.to_upper(), r, _ink_color(), 0, TEXT_SHADOW)
	if sub != "":
		var low := Rect2(r.position.x, r.end.y - 6.0, r.size.x, SUB_PX)
		_line(_font(&"LabelLabel", 0), SUB_PX, 0.62, sub.to_upper(), low, Pal.FLESH, 0, TEXT_SHADOW)


func _draw_slab() -> void:
	var outer := Rect2(Vector2.ZERO, item_size(sub != ""))
	_slab.draw_colored_polygon(CharStoneRow._chamfer(Rect2(DROP, outer.size), CHAMFER + OUTLINE),
		Color(Pal.INK, 1.0 - _heat))
	outer.position.y = _dy()
	_slab.draw_colored_polygon(CharStoneRow._chamfer(outer, CHAMFER + OUTLINE), Pal.VOID)
	var inner := outer.grow(-OUTLINE)
	var pts := CharStoneRow._chamfer(inner, CHAMFER)
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append((p - inner.position) / inner.size)
	var dim := DIM_DISABLED if disabled else (DIM_PRESSED if _sunk() else DIM_IDLE)
	var tint := Color.WHITE.lerp(Pal.VOID_DEEP, dim) * lerpf(1.0, CharStoneRow.LIT, 0.0 if _sunk() else _heat)
	var id := &"menu_slab_large" if sub != "" else StringName("menu_slab_%d" % (index % SLABS + 1))
	_slab.draw_polygon(pts, PackedColorArray([Color(tint, 1.0)]), uvs, UiAssets.texture(id, Vector2i(inner.size)))


func paint_glow(on: CanvasItem, at: Vector2, alpha: float) -> void:
	if _heat <= 0.0:
		return
	var r := Rect2(at + Vector2(0, _dy()), item_size(sub != "")).grow(CharStoneRow.GLOW_PAD)
	var k := _heat * alpha * CharStoneRow.GLOW * (GLOW_PRESSED if _sunk() else 1.0)
	for id: StringName in [CharStoneRow.SOFT_ID, CharStoneRow.RIM_ID]:
		var soft := id == CharStoneRow.SOFT_ID
		var c := Pal.ALARM.lerp(Pal.BLOOD, CharStoneRow.SOFT_MIX if soft else 0.0)
		_glow_slice(id).modulate_color = Color(c, k * (_pulse() if soft else lerpf(1.0, _pulse(), 0.4)))
		on.draw_style_box(_glow_slice(id), r)


## Poświata kamienia postaci (220×248) rozciągnięta 9-slice na szeroką tabliczkę.
static func _glow_slice(id: StringName) -> StyleBoxTexture:
	if not _glow_box.has(id):
		var sb := StyleBoxTexture.new()
		sb.texture = UiAssets.texture(id)
		sb.set_texture_margin_all(GLOW_CORNER)
		_glow_box[id] = sb
	return _glow_box[id]
