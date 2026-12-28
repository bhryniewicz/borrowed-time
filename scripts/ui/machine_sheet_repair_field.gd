# Pole na pieczątkę NAPRAW na KARCIE MASZYNY: słowo, cena i Zawór w kreskowanym obrysie (paper_stamp_field.gd). Za mało
# Zaworów – pole blednie, cena jest czerwona. Po naprawie spada odcisk firmy i zostaje. Klawiatura idzie bokiem
# (strzałki karty przełączają Maszyny), więc bez fokusu.
extends "res://scripts/ui/paper_stamp_field.gd"

const PX := 23
const MIN_PX := 15
const VALVE := &"icon_scrap"
const ICON := 28.0
const GAP := 6.0
const PRICE_GAP := 12.0
const STAMP_OUT := Vector2(0, 5)  # odcisk wychodzi nad i pod pole
const DROP_S := 0.12
const DROP_K := 1.7

var _price := 0


func _init(r: Rect2) -> void:
	super(r, Rect2(Vector2.ZERO, r.size), PX, Rect2(), RULE_MIN_PX, true)
	focus_mode = Control.FOCUS_NONE
	word.visible = false  # słowo, cena i znak rysują się razem, na środku


func offer(price: int, can: bool) -> void:
	if _done:
		reopen()
		remove_child(imprint)
		imprint.queue_free()
		imprint = null
	_price = price
	word.text = "%s %d" % [tr("UI_REPAIR_DO"), price]
	enabled = can


func stamped() -> bool:
	return _done


func stamp() -> void:
	close(true)
	_spent_a = OFF_A
	set_imprint(LevelPaper.stamp(Rect2(-STAMP_OUT, size + STAMP_OUT * 2.0), TILT))
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	imprint.visible = true
	AudioHub.play("stamp_hit")
	queue_redraw()
	if Settings.reduce_motion:
		return
	imprint.scale = Vector2.ONE * DROP_K
	imprint.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(imprint, "scale", Vector2.ONE, DROP_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(imprint, "modulate:a", 1.0, DROP_S)


func _draw() -> void:
	super()
	if _done:
		return
	var f := DocFont.BOLD
	var say := tr("UI_REPAIR_DO")
	var num := str(_price)
	var px := PX
	while px > MIN_PX and _row(f, say, num, px) > size.x - PAD * 2.0:
		px -= 1
	var x := roundf((size.x - _row(f, say, num, px)) * 0.5)
	var y := roundf((size.y + f.get_ascent(px) - f.get_descent(px)) * 0.5) + 1.0
	draw_string(f, Vector2(x, y), say, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tone())
	x += _w(f, say, px) + PRICE_GAP
	draw_string(f, Vector2(x, y), num, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Pal.INK if enabled else Pal.BLOOD)
	x += _w(f, num, px) + GAP
	draw_texture_rect(UiAssets.texture(VALVE), Rect2(x, roundf((size.y - ICON) * 0.5), ICON, ICON), false,
		Color(1, 1, 1, 1.0 if enabled else OFF_A))


static func _row(f: Font, say: String, num: String, px: int) -> float:
	return _w(f, say, px) + PRICE_GAP + _w(f, num, px) + GAP + ICON


static func _w(f: Font, s: String, px: int) -> float:
	return ceilf(f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
