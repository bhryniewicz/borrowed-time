# MenuStoneButton – pozycja menu głównego (21.12.2026): PlaqueButton (napis, druga linia, stany, dźwięki bez zmian)
# narysowany jako kamienna płyta o ściętych rogach (`menu_stone` 554×75 / `menu_stone_large` 580×124) – jak kamienie
# wyboru postaci. Stany (tylko Pal): zwykły – kamień przygaszony, napis `bone-shade`; wyróżniony – pełna jasność,
# obrys `bone-shade`; najechany / fokus – uniesiony o LIFT_PX, obrys `bone`, z boków znaki `blood`; wciśnięty – w dół;
# nieaktywny – prawie czarny. „Ogranicz ruch” – bez przesunięć.
class_name MenuStoneButton
extends PlaqueButton

const SLAB := &"menu_stone"
const SLAB_LARGE := &"menu_stone_large"
const CHAMFER := 12.0
const LIFT_PX := 4.0
const DIM_IDLE := 0.30
const DIM_DISABLED := 0.80
const MARK := Vector2(8, 26)  # znak boczny najechanej pozycji (px)
const MARK_GAP := 14.0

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


static func make_stone(caption: String, size_px: Vector2, is_primary := false, sub_line := "") -> MenuStoneButton:
	var b := MenuStoneButton.new()
	b.text = caption
	b.sub = sub_line
	b.primary = is_primary
	b.custom_minimum_size = size_px
	return b


func _face() -> Rect2:
	var large := sub != ""
	var ts := Vector2(UiAssets.frame_size(SLAB_LARGE if large else SLAB, Vector2i(554, 75)))
	var w := ts.x if large else size.x - SHADOW
	return Rect2(floorf((size.x - SHADOW - w) * 0.5), floorf((size.y - SHADOW - ts.y) * 0.5), w, ts.y)


func _dy() -> float:
	if Settings.reduce_motion or disabled:
		return 0.0
	return 2.0 if _sunk() else (-LIFT_PX if _hovered() else 0.0)


func _draw() -> void:
	if text != _fitted_text:
		_fit.call_deferred()
	_slab.queue_redraw()
	var r := _face()
	r.position.y += _dy()
	var hot := _hovered() or _sunk()
	if hot or (primary and not disabled):
		var pts := _chamfer(r.grow(-1.5))
		pts.append(pts[0])
		draw_polyline(pts, Pal.BONE if hot else Pal.BONE_SHADE, 3.0 if hot else 2.0)
	if hot:
		for x: float in [r.position.x - MARK_GAP - MARK.x, r.end.x + MARK_GAP]:
			var m := Rect2(Vector2(x, r.get_center().y - MARK.y * 0.5).round(), MARK)
			draw_rect(m.grow(2.0), Pal.INK)
			draw_rect(m, Pal.BLOOD)
	_text(r.grow_individual(-CHAMFER, 0, -CHAMFER, 0), hot or primary)


func _draw_slab() -> void:
	var r := _face()
	_slab.draw_colored_polygon(_chamfer(Rect2(r.position + Vector2.ONE * SHADOW, r.size)), Pal.INK)
	r.position.y += _dy()
	var lit := primary or _hovered() or _sunk()
	var tint := Color.WHITE.lerp(Pal.VOID_DEEP, DIM_DISABLED if disabled else (0.0 if lit else DIM_IDLE))
	var id := SLAB_LARGE if sub != "" else SLAB
	_slab.draw_texture_rect(UiAssets.texture(id, Vector2i(r.size)), r, false, tint)


static func _chamfer(r: Rect2) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	var c := CHAMFER
	return PackedVector2Array([Vector2(a.x + c, a.y), Vector2(b.x - c, a.y), Vector2(b.x, a.y + c),
		Vector2(b.x, b.y - c), Vector2(b.x - c, b.y), Vector2(a.x + c, b.y), Vector2(a.x, b.y - c),
		Vector2(a.x, a.y + c)])
